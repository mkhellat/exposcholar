#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Auth Decorators module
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
Enhanced authentication and authorization decorators for admin endpoints
"""
import logging
import time
from functools import wraps
from django.contrib.auth.decorators import login_required  # pyright: ignore[reportMissingImports]
from django.contrib.auth.decorators import user_passes_test  # pyright: ignore[reportMissingImports]
from django.http import JsonResponse, HttpResponseForbidden  # pyright: ignore[reportMissingImports]
from django.shortcuts import redirect  # pyright: ignore[reportMissingImports]
from django.contrib import messages  # pyright: ignore[reportMissingImports]
from django.core.cache import cache  # pyright: ignore[reportMissingImports]
from django.conf import settings  # pyright: ignore[reportMissingImports]
from .rate_limiting import admin_rate_limit, log_rate_limit_violation

logger = logging.getLogger(__name__)


def is_superuser(user):
    """Check if user is a superuser"""
    return user.is_superuser


def is_staff(user):
    """Check if user is staff"""
    return user.is_staff


def is_admin(user):
    """Check if user has admin privileges (superuser or staff)"""
    return user.is_superuser or user.is_staff


def has_admin_permission(user):
    """Check if user has admin permission for payment operations"""
    return user.is_superuser or (user.is_staff and user.has_perm('accounts.can_manage_payments'))


def has_payment_admin_permission(user):
    """Check if user has payment admin permissions"""
    return user.is_superuser or (
        user.is_staff and (
            user.has_perm('accounts.can_manage_payments') or
            user.has_perm('accounts.can_approve_payments') or
            user.has_perm('accounts.can_process_refunds')
        )
    )


def has_analytics_permission(user):
    """Check if user has analytics permissions"""
    return user.is_superuser or (
        user.is_staff and (
            user.has_perm('accounts.can_view_payment_analytics') or
            user.has_perm('accounts.can_view_fraud_detection') or
            user.has_perm('accounts.can_view_revenue_reports') or
            user.has_perm('accounts.can_view_tax_reports')
        )
    )


def has_subscription_admin_permission(user):
    """Check if user has subscription admin permissions"""
    return user.is_superuser or (
        user.is_staff and (
            user.has_perm('accounts.can_manage_subscriptions') or
            user.has_perm('accounts.can_modify_subscription_plans')
        )
    )


def admin_required(view_func):
    """
    Decorator that requires user to be authenticated and have admin privileges
    """
    @wraps(view_func)
    def wrapper(request, *args, **kwargs):
        if not request.user.is_authenticated:
            if request.headers.get('Accept') == 'application/json':
                return JsonResponse({'error': 'Authentication required'}, status=401)
            return redirect('accounts:login')
        
        if not is_admin(request.user):
            logger.warning(f"Unauthorized admin access attempt by user {request.user.id}")
            if request.headers.get('Accept') == 'application/json':
                return JsonResponse({'error': 'Admin privileges required'}, status=403)
            try:
                messages.error(request, "You don't have permission to access this page.")
            except Exception:
                pass
            return redirect('accounts:subscription')
        
        return view_func(request, *args, **kwargs)
    return wrapper


def superuser_required(view_func):
    """
    Decorator that requires user to be authenticated and be a superuser
    """
    @wraps(view_func)
    def wrapper(request, *args, **kwargs):
        if not request.user.is_authenticated:
            if request.headers.get('Accept') == 'application/json':
                return JsonResponse({'error': 'Authentication required'}, status=401)
            return redirect('accounts:admin_login')
        
        if not is_superuser(request.user):
            logger.warning(f"Unauthorized superuser access attempt by user {request.user.id}")
            if request.headers.get('Accept') == 'application/json':
                return JsonResponse({'error': 'Superuser privileges required'}, status=403)
            try:
                messages.error(request, "You don't have permission to access this page.")
            except Exception:
                pass
            return redirect('accounts:subscription')
        
        return view_func(request, *args, **kwargs)
    return wrapper


def payment_admin_required(view_func):
    """
    Decorator that requires user to be authenticated and have payment admin permissions
    """
    @wraps(view_func)
    def wrapper(request, *args, **kwargs):
        if not request.user.is_authenticated:
            if request.headers.get('Accept') == 'application/json':
                return JsonResponse({'error': 'Authentication required'}, status=401)
            return redirect('accounts:admin_login')
        
        if not has_payment_admin_permission(request.user):
            logger.warning(f"Unauthorized payment admin access attempt by user {request.user.id}")
            if request.headers.get('Accept') == 'application/json':
                return JsonResponse({'error': 'Payment admin privileges required'}, status=403)
            try:
                messages.error(request, "You don't have permission to manage payments.")
            except Exception:
                pass
            return redirect('accounts:subscription')
        
        return view_func(request, *args, **kwargs)
    return wrapper


def analytics_admin_required(view_func):
    """
    Decorator that requires user to be authenticated and have analytics permissions
    """
    @wraps(view_func)
    def wrapper(request, *args, **kwargs):
        if not request.user.is_authenticated:
            if request.headers.get('Accept') == 'application/json':
                return JsonResponse({'error': 'Authentication required'}, status=401)
            return redirect('accounts:admin_login')
        
        if not has_analytics_permission(request.user):
            logger.warning(f"Unauthorized analytics access attempt by user {request.user.id}")
            if request.headers.get('Accept') == 'application/json':
                return JsonResponse({'error': 'Analytics privileges required'}, status=403)
            try:
                messages.error(request, "You don't have permission to view analytics.")
            except Exception:
                pass
            return redirect('accounts:subscription')
        
        return view_func(request, *args, **kwargs)
    return wrapper


def subscription_admin_required(view_func):
    """
    Decorator that requires user to be authenticated and have subscription admin permissions
    """
    @wraps(view_func)
    def wrapper(request, *args, **kwargs):
        if not request.user.is_authenticated:
            if request.headers.get('Accept') == 'application/json':
                return JsonResponse({'error': 'Authentication required'}, status=401)
            return redirect('accounts:admin_login')
        
        if not has_subscription_admin_permission(request.user):
            logger.warning(f"Unauthorized subscription admin access attempt by user {request.user.id}")
            if request.headers.get('Accept') == 'application/json':
                return JsonResponse({'error': 'Subscription admin privileges required'}, status=403)
            try:
                messages.error(request, "You don't have permission to manage subscriptions.")
            except Exception:
                pass
            return redirect('accounts:subscription')
        
        return view_func(request, *args, **kwargs)
    return wrapper


def secure_admin_required(view_func):
    """
    Enhanced admin decorator with rate limiting and security checks
    """
    @wraps(view_func)
    @admin_rate_limit(max_requests=20, window_seconds=60)
    def wrapper(request, *args, **kwargs):
        # Check authentication
        if not request.user.is_authenticated:
            log_rate_limit_violation(request, view_func.__name__, "admin_auth")
            if request.headers.get('Accept') == 'application/json':
                return JsonResponse({'error': 'Authentication required'}, status=401)
            return redirect('accounts:admin_login')
        
        # Check admin privileges
        if not is_admin(request.user):
            log_rate_limit_violation(request, view_func.__name__, "admin_unauthorized")
            logger.warning(f"Unauthorized admin access attempt by user {request.user.id} from IP {request.META.get('REMOTE_ADDR')}")
            if request.headers.get('Accept') == 'application/json':
                return JsonResponse({'error': 'Admin privileges required'}, status=403)
            try:
                messages.error(request, "You don't have permission to access this page.")
            except Exception:
                pass
            return redirect('accounts:subscription')
        
        # Check for suspicious activity
        if is_suspicious_admin_activity(request):
            log_rate_limit_violation(request, view_func.__name__, "admin_suspicious")
            logger.warning(f"Suspicious admin activity detected for user {request.user.id}")
            if request.headers.get('Accept') == 'application/json':
                return JsonResponse({'error': 'Suspicious activity detected'}, status=429)
            try:
                messages.error(request, "Suspicious activity detected. Please try again later.")
            except Exception:
                pass
            return redirect('accounts:subscription')
        
        return view_func(request, *args, **kwargs)
    return wrapper


def is_suspicious_admin_activity(request):
    """
    Check for suspicious admin activity patterns
    """
    if not request.user.is_authenticated:
        return False
    
    # Check for rapid successive requests
    cache_key = f"admin_activity:{request.user.id}"
    recent_requests = cache.get(cache_key, 0)
    
    if recent_requests > 50:  # More than 50 requests in 5 minutes
        return True
    
    # Increment counter
    cache.set(cache_key, recent_requests + 1, 300)  # 5 minutes
    
    # Check for unusual IP patterns
    ip = request.META.get('REMOTE_ADDR')
    if ip:
        ip_key = f"admin_ip:{ip}"
        ip_requests = cache.get(ip_key, 0)
        
        if ip_requests > 100:  # More than 100 requests from same IP in 10 minutes
            return True
        
        cache.set(ip_key, ip_requests + 1, 600)  # 10 minutes
    
    return False


def audit_admin_action(action_name):
    """
    Decorator to audit admin actions
    """
    def decorator(view_func):
        @wraps(view_func)
        def wrapper(request, *args, **kwargs):
            # Log the admin action
            logger.info(f"Admin action: {action_name} by user {request.user.id} from IP {request.META.get('REMOTE_ADDR')}")
            
            # Call the original view
            result = view_func(request, *args, **kwargs)
            
            # Log successful completion
            logger.info(f"Admin action completed: {action_name} by user {request.user.id}")
            
            return result
        return wrapper
    return decorator


def require_https_admin(view_func):
    """
    Decorator to require HTTPS for admin endpoints in production
    """
    @wraps(view_func)
    def wrapper(request, *args, **kwargs):
        if settings.DEBUG:
            return view_func(request, *args, **kwargs)
        
        if not request.is_secure():
            logger.warning(f"Non-HTTPS admin access attempt by user {request.user.id}")
            if request.headers.get('Accept') == 'application/json':
                return JsonResponse({'error': 'HTTPS required for admin access'}, status=403)
            try:
                messages.error(request, "Admin access requires HTTPS.")
            except Exception:
                # Fallback if messages middleware is not available
                pass
            return redirect('accounts:subscription')
        
        return view_func(request, *args, **kwargs)
    return wrapper


def admin_session_timeout(view_func):
    """
    Decorator to enforce admin session timeout
    """
    @wraps(view_func)
    def wrapper(request, *args, **kwargs):
        if not request.user.is_authenticated:
            return view_func(request, *args, **kwargs)
        
        # Check admin session timeout using SessionManager
        from .session_management import SessionManager
        
        session_key = request.session.session_key
        if session_key:
            # Check if admin session is valid
            if not SessionManager.is_admin_session_valid(session_key):
                # If user is admin but no admin session exists, create one instead of kicking out
                if request.user.is_staff or request.user.is_superuser:
                    # Create admin session for admin users accessing custom admin views
                    SessionManager.create_admin_session(
                        session_key,
                        request.user,
                        ip_address=request.META.get('REMOTE_ADDR'),
                        user_agent=request.META.get('HTTP_USER_AGENT')
                    )
                else:
                    # Non-admin users trying to access admin views
                    if request.headers.get('Accept') == 'application/json':
                        return JsonResponse({'error': 'Admin privileges required'}, status=403)
                    try:
                        messages.error(request, "You don't have permission to access this page.")
                    except Exception:
                        pass
                    return redirect('accounts:subscription')
            else:
                # Extend admin session on activity
                SessionManager.extend_admin_session(session_key, request.user)
        
        return view_func(request, *args, **kwargs)
    return wrapper


# Combined decorators for common use cases
def secure_admin_view(action_name=None):
    """
    Combined decorator for secure admin views with all security measures
    """
    def decorator(view_func):
        decorators = [
            require_https_admin,
            admin_session_timeout,
            secure_admin_required,
        ]
        
        if action_name:
            decorators.append(audit_admin_action(action_name))
        
        # Apply decorators in reverse order
        for decorator_func in reversed(decorators):
            view_func = decorator_func(view_func)
        
        return view_func
    return decorator


def secure_payment_admin_view(action_name=None):
    """
    Combined decorator for secure payment admin views
    """
    def decorator(view_func):
        decorators = [
            require_https_admin,
            admin_session_timeout,
            payment_admin_required,
            admin_rate_limit(max_requests=10, window_seconds=300),
        ]
        
        if action_name:
            decorators.append(audit_admin_action(action_name))
        
        # Apply decorators in reverse order
        for decorator_func in reversed(decorators):
            view_func = decorator_func(view_func)
        
        return view_func
    return decorator


def secure_analytics_admin_view(action_name=None):
    """
    Combined decorator for secure analytics admin views
    """
    def decorator(view_func):
        decorators = [
            require_https_admin,
            admin_session_timeout,
            analytics_admin_required,
            admin_rate_limit(max_requests=20, window_seconds=60),
        ]
        
        if action_name:
            decorators.append(audit_admin_action(action_name))
        
        # Apply decorators in reverse order
        for decorator_func in reversed(decorators):
            view_func = decorator_func(view_func)
        
        return view_func
    return decorator


def secure_subscription_admin_view(action_name=None):
    """
    Combined decorator for secure subscription admin views
    """
    def decorator(view_func):
        decorators = [
            require_https_admin,
            admin_session_timeout,
            subscription_admin_required,
            admin_rate_limit(max_requests=15, window_seconds=60),
        ]
        
        if action_name:
            decorators.append(audit_admin_action(action_name))
        
        # Apply decorators in reverse order
        for decorator_func in reversed(decorators):
            view_func = decorator_func(view_func)
        
        return view_func
    return decorator
