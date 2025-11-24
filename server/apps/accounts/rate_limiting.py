#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Rate Limiting module
#    Copyright (C) 2025 ExpoScholar contributors
#
#    This program is free software; you can redistribute it and/or
#    modify it under the terms of the GNU General Public License as
#    published by the Free Software Foundation; either version 3, or
#    (at your option) any later version.
#
#    This program is distributed in the hope that it will be useful,
#    but WITHOUT ANY WARRANTY; without even the implied warranty of
#    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
#    General Public License for more details.
#
#    You should have received a copy of the GNU General Public License
#    along with this program; if not, write to the Free Software
#    Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
#    02111-1307, USA.
#
#    See also https://www.gnu.org/licenses/gpl.html
#
#    IMPORTANT: This software includes additional non-commercial use
#    restrictions. See the LICENSE file for complete terms.

"""
Rate limiting decorators and utilities for payment endpoints
"""
import time
import hashlib
from functools import wraps
from django.core.cache import cache  # pyright: ignore[reportMissingImports]
from django.http import JsonResponse  # pyright: ignore[reportMissingImports]
from django.conf import settings  # pyright: ignore[reportMissingImports]
import logging

logger = logging.getLogger(__name__)


def rate_limit(max_requests=10, window_seconds=60, key_func=None):
    """
    Rate limiting decorator for payment endpoints
    
    Args:
        max_requests: Maximum number of requests allowed in the time window
        window_seconds: Time window in seconds
        key_func: Function to generate cache key (defaults to user-based key)
    """
    def decorator(view_func):
        @wraps(view_func)
        def wrapper(request, *args, **kwargs):
            # Generate cache key
            if key_func:
                cache_key = key_func(request)
            else:
                # Default: user-based rate limiting
                if request.user.is_authenticated:
                    cache_key = f"rate_limit:user:{request.user.id}:{view_func.__name__}"
                else:
                    # IP-based rate limiting for anonymous users
                    ip = get_client_ip(request)
                    cache_key = f"rate_limit:ip:{ip}:{view_func.__name__}"
            
            # Get current request count
            current_requests = cache.get(cache_key, 0)
            
            # Check if rate limit exceeded
            if current_requests >= max_requests:
                logger.warning(f"Rate limit exceeded for {cache_key}")
                return JsonResponse({
                    'success': False,
                    'error': 'Rate limit exceeded. Please try again later.',
                    'retry_after': window_seconds
                }, status=429)
            
            # Increment request count
            cache.set(cache_key, current_requests + 1, window_seconds)
            
            # Call the original view
            return view_func(request, *args, **kwargs)
        
        return wrapper
    return decorator


def payment_rate_limit(max_requests=5, window_seconds=300):
    """
    Specialized rate limiting for payment endpoints
    More restrictive than general rate limiting
    """
    return rate_limit(max_requests=max_requests, window_seconds=window_seconds)


def admin_rate_limit(max_requests=20, window_seconds=60):
    """
    Rate limiting for admin endpoints
    """
    return rate_limit(max_requests=max_requests, window_seconds=window_seconds)


def get_client_ip(request):
    """
    Get the client's IP address from the request
    """
    x_forwarded_for = request.META.get('HTTP_X_FORWARDED_FOR')
    if x_forwarded_for:
        ip = x_forwarded_for.split(',')[0].strip()
    else:
        ip = request.META.get('REMOTE_ADDR')
    return ip


def payment_fingerprint_key(request):
    """
    Generate a unique key based on payment fingerprint
    Combines user ID, IP, and user agent for more precise rate limiting
    """
    if request.user.is_authenticated:
        user_id = request.user.id
    else:
        user_id = 'anonymous'
    
    ip = get_client_ip(request)
    user_agent = request.META.get('HTTP_USER_AGENT', '')
    
    # Create a hash of the fingerprint
    fingerprint = f"{user_id}:{ip}:{user_agent}"
    fingerprint_hash = hashlib.md5(fingerprint.encode()).hexdigest()
    
    return f"rate_limit:payment:{fingerprint_hash}"


def check_payment_abuse(request, user=None):
    """
    Check for potential payment abuse patterns
    Returns True if abuse is detected
    """
    if user and user.is_authenticated:
        # Check user's payment history
        from .models import SubscriptionPayment
        
        # Count recent failed payments
        recent_failures = SubscriptionPayment.objects.filter(
            subscription__user=user,
            status='failed',
            payment_date__gte=time.timezone.now() - time.timezone.timedelta(hours=24)
        ).count()
        
        if recent_failures > 5:
            logger.warning(f"Potential payment abuse detected for user {user.id}")
            return True
    
    # Check IP-based patterns
    ip = get_client_ip(request)
    ip_key = f"payment_abuse:ip:{ip}"
    
    # Count recent payment attempts from this IP
    recent_attempts = cache.get(ip_key, 0)
    if recent_attempts > 10:  # More than 10 payment attempts in 1 hour
        logger.warning(f"Potential payment abuse detected from IP {ip}")
        return True
    
    # Increment counter
    cache.set(ip_key, recent_attempts + 1, 3600)  # 1 hour
    
    return False


def log_rate_limit_violation(request, endpoint, limit_type="general"):
    """
    Log rate limit violations for monitoring
    """
    user_id = request.user.id if request.user.is_authenticated else 'anonymous'
    ip = get_client_ip(request)
    user_agent = request.META.get('HTTP_USER_AGENT', '')
    
    logger.warning(f"Rate limit violation: {limit_type} - User: {user_id}, IP: {ip}, Endpoint: {endpoint}, UA: {user_agent}")


# Rate limiting configurations
PAYMENT_RATE_LIMITS = {
    'stripe_create_payment_intent': {'max_requests': 5, 'window_seconds': 300},
    'paypal_create_payment': {'max_requests': 5, 'window_seconds': 300},
    'stripe_payment_confirm': {'max_requests': 10, 'window_seconds': 300},
    'paypal_payment_success': {'max_requests': 10, 'window_seconds': 300},
    'subscription_payment': {'max_requests': 3, 'window_seconds': 600},
}

ADMIN_RATE_LIMITS = {
    'admin_payment_refund': {'max_requests': 10, 'window_seconds': 300},
    'admin_bulk_refund': {'max_requests': 5, 'window_seconds': 600},
    'admin_payment_analytics': {'max_requests': 20, 'window_seconds': 60},
}


def get_rate_limit_config(endpoint_name, limit_type="payment"):
    """
    Get rate limit configuration for a specific endpoint
    """
    if limit_type == "payment":
        return PAYMENT_RATE_LIMITS.get(endpoint_name, {'max_requests': 5, 'window_seconds': 300})
    elif limit_type == "admin":
        return ADMIN_RATE_LIMITS.get(endpoint_name, {'max_requests': 20, 'window_seconds': 60})
    else:
        return {'max_requests': 10, 'window_seconds': 60}
