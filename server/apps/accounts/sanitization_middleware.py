#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Django middleware: Sanitization Middleware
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
Input sanitization middleware for ExpoScholar
Comprehensive request/response sanitization for security
"""
import logging
from typing import Dict, Any

# Django imports with type ignore for linter
from django.http import HttpRequest, HttpResponse  # type: ignore
from django.core.exceptions import ValidationError  # type: ignore
from django.utils.deprecation import MiddlewareMixin  # type: ignore
from django.contrib import messages  # type: ignore

from .input_sanitization import InputSanitizer, sanitize_request_data

logger = logging.getLogger(__name__)


class InputSanitizationMiddleware(MiddlewareMixin):
    """
    Middleware for comprehensive input sanitization
    """
    
    def process_request(self, request: HttpRequest) -> None:
        """
        Sanitize incoming request data
        """
        try:
            # Sanitize GET parameters
            if request.GET:
                request.GET = self._sanitize_querydict(request.GET, 'query')
            
            # Sanitize POST data
            if request.POST:
                request.POST = self._sanitize_querydict(request.POST, 'post')
            
            # Sanitize JSON data
            if hasattr(request, 'json_data') and request.json_data:
                request.json_data = self._sanitize_json_data(request.json_data)
            
            # Sanitize headers (basic sanitization)
            request.META = self._sanitize_headers(request.META)
            
        except ValidationError as e:
            logger.warning(f"Input sanitization failed for {request.path}: {e}")
            # Don't block the request, but log the issue
            pass
        except Exception as e:
            logger.error(f"Unexpected error in input sanitization: {e}")
            # Don't block the request
            pass
    
    def process_response(self, request: HttpRequest, response: HttpResponse) -> HttpResponse:
        """
        Add security headers to response
        """
        try:
            # Import settings safely
            from django.conf import settings  # type: ignore
            
            # Add security headers
            response['X-Content-Type-Options'] = 'nosniff'
            response['X-Frame-Options'] = 'DENY'
            response['X-XSS-Protection'] = '1; mode=block'
            response['Referrer-Policy'] = 'strict-origin-when-cross-origin'
            
            # Use different CSP policies for development vs production
            if settings.DEBUG: 
                # Development: More permissive CSP for localhost development with Bootstrap CDN support
                response['Content-Security-Policy'] = "default-src 'self' 'unsafe-inline' 'unsafe-eval' data: blob:; script-src 'self' 'unsafe-inline' 'unsafe-eval' https://cdn.jsdelivr.net https://code.jquery.com; style-src 'self' 'unsafe-inline' 'unsafe-eval' https://cdn.jsdelivr.net https://fonts.googleapis.com https://cdnjs.cloudflare.com; img-src 'self' data: blob: http: https: https://flagcdn.com; font-src 'self' data: http: https: https://fonts.gstatic.com https://cdnjs.cloudflare.com; media-src 'self' blob:; connect-src 'self' http: https: ws: wss:; frame-ancestors 'self';"
            else:
                # Production: Allow external CDN resources for Bootstrap, jQuery, Google Fonts, flag images, and blob URLs for media
                response['Content-Security-Policy'] = "default-src 'self'; script-src 'self' 'unsafe-inline' 'unsafe-eval' https://cdn.jsdelivr.net https://code.jquery.com; style-src 'self' 'unsafe-inline' https://cdn.jsdelivr.net https://fonts.googleapis.com https://cdnjs.cloudflare.com; img-src 'self' data: https: https://flagcdn.com; font-src 'self' data: https://fonts.gstatic.com https://cdn.jsdelivr.net https://cdnjs.cloudflare.com; media-src 'self' blob:; connect-src 'self' https:; frame-ancestors 'none';"
            
            # Add input sanitization header
            response['X-Input-Sanitized'] = 'true'
            
        except Exception as e:
            logger.error(f"Error adding security headers: {e}")
        
        return response
    
    def _sanitize_querydict(self, querydict, data_type: str = 'general'):
        """
        Sanitize Django QueryDict
        """
        try:
            # Convert QueryDict to regular dict
            data = dict(querydict)
            
            # Sanitize the data
            sanitized_data = sanitize_request_data(data, data_type)
            
            # Create new QueryDict with sanitized data
            from django.http import QueryDict  # type: ignore
            new_querydict = QueryDict(mutable=True)
            
            for key, value in sanitized_data.items():
                if isinstance(value, list):
                    for item in value:
                        new_querydict.appendlist(key, item)
                else:
                    new_querydict[key] = value
            
            return new_querydict
            
        except Exception as e:
            logger.error(f"Error sanitizing QueryDict: {e}")
            return querydict
    
    def _sanitize_json_data(self, json_data: Dict[str, Any]) -> Dict[str, Any]:
        """
        Sanitize JSON request data
        """
        try:
            # Determine data type based on URL path
            if 'payment' in str(json_data.get('url', '')):
                return sanitize_request_data(json_data, 'payment')
            elif 'admin' in str(json_data.get('url', '')):
                return sanitize_request_data(json_data, 'admin')
            else:
                return sanitize_request_data(json_data, 'general')
                
        except Exception as e:
            logger.error(f"Error sanitizing JSON data: {e}")
            return json_data
    
    def _sanitize_headers(self, headers: Dict[str, str]) -> Dict[str, str]:
        """
        Sanitize HTTP headers (basic sanitization)
        """
        try:
            sanitized_headers = {}
            
            for key, value in headers.items():
                if isinstance(value, str):
                    # Basic sanitization for headers
                    sanitized_value = InputSanitizer.sanitize_text(value, max_length=1000)
                    sanitized_headers[key] = sanitized_value
                else:
                    sanitized_headers[key] = value
            
            return sanitized_headers
            
        except Exception as e:
            logger.error(f"Error sanitizing headers: {e}")
            return headers


class PaymentSanitizationMiddleware(MiddlewareMixin):
    """
    Specialized middleware for payment-related requests
    """
    
    PAYMENT_PATHS = [
        '/accounts/subscription/payment/',
        '/accounts/webhooks/',
        '/accounts/admin/payments/',
        '/accounts/admin/refunds/',
    ]
    
    def process_request(self, request: HttpRequest) -> None:
        """
        Enhanced sanitization for payment requests
        """
        if not self._is_payment_request(request):
            return
        
        try:
            # Enhanced sanitization for payment data
            if request.POST:
                request.POST = self._sanitize_payment_data(request.POST)
            
            if hasattr(request, 'json_data') and request.json_data:
                request.json_data = InputSanitizer.sanitize_payment_data(request.json_data)
            
            # Log payment request for audit
            self._log_payment_request(request)
            
        except ValidationError as e:
            logger.warning(f"Payment data sanitization failed: {e}")
            # Add error message for payment requests
            messages.error(request, "Invalid payment data received")
        except Exception as e:
            logger.error(f"Unexpected error in payment sanitization: {e}")
    
    def _is_payment_request(self, request: HttpRequest) -> bool:
        """
        Check if request is payment-related
        """
        path = request.path
        return any(payment_path in path for payment_path in self.PAYMENT_PATHS)
    
    def _sanitize_payment_data(self, querydict):
        """
        Sanitize payment-specific data
        """
        try:
            data = dict(querydict)
            sanitized_data = InputSanitizer.sanitize_payment_data(data)
            
            from django.http import QueryDict  # type: ignore
            new_querydict = QueryDict(mutable=True)
            
            for key, value in sanitized_data.items():
                if isinstance(value, list):
                    for item in value:
                        new_querydict.appendlist(key, item)
                else:
                    new_querydict[key] = value
            
            return new_querydict
            
        except Exception as e:
            logger.error(f"Error sanitizing payment data: {e}")
            return querydict
    
    def _log_payment_request(self, request: HttpRequest) -> None:
        """
        Log payment request for audit
        """
        try:
            from .audit_logging import log_payment_created
            
            # Extract payment information
            payment_data = {
                'amount': request.POST.get('amount'),
                'currency': request.POST.get('currency'),
                'payment_method': request.POST.get('payment_method'),
                'plan_id': request.POST.get('plan_id'),
            }
            
            # Log the payment request
            log_payment_created(
                payment_data,
                user=request.user if request.user.is_authenticated else None,
                ip_address=request.META.get('REMOTE_ADDR'),
                user_agent=request.META.get('HTTP_USER_AGENT')
            )
            
        except Exception as e:
            logger.error(f"Error logging payment request: {e}")


class AdminSanitizationMiddleware(MiddlewareMixin):
    """
    Specialized middleware for admin requests
    """
    
    ADMIN_PATHS = [
        '/accounts/admin/',
        '/admin/',
    ]
    
    def process_request(self, request: HttpRequest) -> None:
        """
        Enhanced sanitization for admin requests
        """
        if not self._is_admin_request(request):
            return
        
        try:
            # Enhanced sanitization for admin data
            if request.POST:
                request.POST = self._sanitize_admin_data(request.POST)
            
            if hasattr(request, 'json_data') and request.json_data:
                request.json_data = InputSanitizer.sanitize_admin_input(request.json_data)
            
            # Log admin request for audit
            self._log_admin_request(request)
            
        except ValidationError as e:
            logger.warning(f"Admin data sanitization failed: {e}")
            # Add error message for admin requests
            messages.error(request, "Invalid admin data received")
        except Exception as e:
            logger.error(f"Unexpected error in admin sanitization: {e}")
    
    def _is_admin_request(self, request: HttpRequest) -> bool:
        """
        Check if request is admin-related
        """
        path = request.path
        return any(admin_path in path for admin_path in self.ADMIN_PATHS)
    
    def _sanitize_admin_data(self, querydict):
        """
        Sanitize admin-specific data
        """
        try:
            data = dict(querydict)
            sanitized_data = InputSanitizer.sanitize_admin_input(data)
            
            from django.http import QueryDict  # type: ignore
            new_querydict = QueryDict(mutable=True)
            
            for key, value in sanitized_data.items():
                if isinstance(value, list):
                    for item in value:
                        new_querydict.appendlist(key, item)
                else:
                    new_querydict[key] = value
            
            return new_querydict
            
        except Exception as e:
            logger.error(f"Error sanitizing admin data: {e}")
            return querydict
    
    def _log_admin_request(self, request: HttpRequest) -> None:
        """
        Log admin request for audit
        """
        try:
            # Only log for authenticated users
            if request.user.is_authenticated:
                from .audit_logging import log_admin_login
                
                # Log the admin request
                log_admin_login(
                    request.user,
                    ip_address=request.META.get('REMOTE_ADDR'),
                    user_agent=request.META.get('HTTP_USER_AGENT')
                )
            
        except Exception as e:
            logger.error(f"Error logging admin request: {e}")


class SuspiciousActivityMiddleware(MiddlewareMixin):
    """
    Middleware for detecting and logging suspicious activity
    """
    
    def process_request(self, request: HttpRequest) -> None:
        """
        Detect suspicious activity in requests
        """
        try:
            # Check for suspicious patterns in request data
            suspicious_detected = False
            
            # Check GET parameters
            if request.GET:
                for key, value in request.GET.items():
                    if isinstance(value, str) and InputSanitizer.detect_suspicious_input(value):
                        suspicious_detected = True
                        break
            
            # Check POST data
            if request.POST:
                for key, value in request.POST.items():
                    if isinstance(value, str) and InputSanitizer.detect_suspicious_input(value):
                        suspicious_detected = True
                        break
            
            # Check headers
            for key, value in request.META.items():
                if isinstance(value, str) and InputSanitizer.detect_suspicious_input(value):
                    suspicious_detected = True
                    break
            
            # Log suspicious activity
            if suspicious_detected:
                self._log_suspicious_activity(request)
                
        except Exception as e:
            logger.error(f"Error detecting suspicious activity: {e}")
    
    def _log_suspicious_activity(self, request: HttpRequest) -> None:
        """
        Log suspicious activity for security monitoring
        """
        try:
            from .audit_logging import log_security_violation
            
            # Extract request information
            request_data = {
                'path': request.path,
                'method': request.method,
                'ip_address': request.META.get('REMOTE_ADDR'),
                'user_agent': request.META.get('HTTP_USER_AGENT'),
                'referer': request.META.get('HTTP_REFERER'),
            }
            
            # Log the suspicious activity
            log_security_violation(
                "Suspicious activity detected in request",
                user=request.user if request.user.is_authenticated else None,
                severity='medium',
                metadata=request_data
            )
            
        except Exception as e:
            logger.error(f"Error logging suspicious activity: {e}")
