#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Input Sanitization module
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
Input sanitization utilities for ExpoScholar
Comprehensive input sanitization for security and data integrity
"""
import re
import html
import urllib.parse
import logging
from typing import Any, Dict, List, Optional, Union
from django.utils.html import strip_tags  # pyright: ignore[reportMissingImports]
from django.core.exceptions import ValidationError  # pyright: ignore[reportMissingImports]
from django.utils.translation import gettext_lazy as _  # pyright: ignore[reportMissingImports]
from django.conf import settings  # pyright: ignore[reportMissingImports]

logger = logging.getLogger(__name__)

# Import bleach for HTML sanitization
try:
    import bleach  # type: ignore
    BLEACH_AVAILABLE = True
except ImportError:
    BLEACH_AVAILABLE = False
    logger.warning("bleach library not available. HTML sanitization will be limited.")


class InputSanitizer:
    """
    Comprehensive input sanitization for security and data integrity
    """
    
    # HTML tags allowed in sanitized content
    ALLOWED_HTML_TAGS = [
        'p', 'br', 'strong', 'em', 'u', 'b', 'i', 'ul', 'ol', 'li',
        'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'blockquote', 'pre', 'code'
    ]
    
    # HTML attributes allowed in sanitized content
    ALLOWED_HTML_ATTRIBUTES = {
        'a': ['href', 'title'],
        'img': ['src', 'alt', 'title', 'width', 'height'],
        'blockquote': ['cite'],
        'pre': ['class'],
        'code': ['class']
    }
    
    # Dangerous patterns to remove
    DANGEROUS_PATTERNS = [
        r'<script[^>]*>.*?</script>',
        r'<iframe[^>]*>.*?</iframe>',
        r'<object[^>]*>.*?</object>',
        r'<embed[^>]*>.*?</embed>',
        r'<form[^>]*>.*?</form>',
        r'<input[^>]*>',
        r'<textarea[^>]*>.*?</textarea>',
        r'<select[^>]*>.*?</select>',
        r'<button[^>]*>.*?</button>',
        r'javascript:',
        r'vbscript:',
        r'data:',
        r'on\w+\s*=',
        r'expression\s*\(',
        r'url\s*\(',
        r'@import',
        r'behavior\s*:',
        r'-moz-binding',
        r'filter\s*:',
        r'progid\s*:',
    ]
    
    # SQL injection patterns
    SQL_INJECTION_PATTERNS = [
        r'union\s+select',
        r'drop\s+table',
        r'delete\s+from',
        r'insert\s+into',
        r'update\s+set',
        r'alter\s+table',
        r'create\s+table',
        r'exec\s*\(',
        r'execute\s*\(',
        r'sp_',
        r'xp_',
        r'--',
        r'/\*.*?\*/',
        r';\s*drop',
        r';\s*delete',
        r';\s*insert',
        r';\s*update',
        r';\s*alter',
        r';\s*create',
    ]
    
    # Path traversal patterns
    PATH_TRAVERSAL_PATTERNS = [
        r'\.\./',
        r'\.\.\\',
        r'%2e%2e%2f',
        r'%2e%2e%5c',
        r'\.\.%2f',
        r'\.\.%5c',
        r'%252e%252e%252f',
        r'%252e%252e%255c',
    ]
    
    @classmethod
    def sanitize_text(cls, text: str, max_length: int = None, allow_html: bool = False) -> str:
        """
        Sanitize general text input
        """
        if not text or not isinstance(text, str):
            return ""
        
        # Strip whitespace
        text = text.strip()
        
        # Remove null bytes
        text = text.replace('\x00', '')
        
        # Remove control characters except newlines and tabs
        text = re.sub(r'[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]', '', text)
        
        if allow_html:
            # Sanitize HTML content
            text = cls.sanitize_html(text)
        else:
            # Remove all HTML tags
            text = strip_tags(text)
            # Decode HTML entities
            text = html.unescape(text)
        
        # Limit length
        if max_length and len(text) > max_length:
            text = text[:max_length]
        
        return text
    
    @classmethod
    def sanitize_html(cls, html_content: str) -> str:
        """
        Sanitize HTML content
        """
        if not html_content or not isinstance(html_content, str):
            return ""
        
        # Remove dangerous patterns first
        for pattern in cls.DANGEROUS_PATTERNS:
            html_content = re.sub(pattern, '', html_content, flags=re.IGNORECASE | re.DOTALL)
        
        if BLEACH_AVAILABLE:
            # Use bleach for comprehensive HTML sanitization
            html_content = bleach.clean(
                html_content,
                tags=cls.ALLOWED_HTML_TAGS,
                attributes=cls.ALLOWED_HTML_ATTRIBUTES,
                strip=True
            )
        else:
            # Fallback to basic HTML sanitization
            html_content = strip_tags(html_content)
            html_content = html.unescape(html_content)
        
        return html_content
    
    @classmethod
    def sanitize_email(cls, email: str) -> str:
        """
        Sanitize email addresses
        """
        if not email or not isinstance(email, str):
            return ""
        
        # Strip whitespace and convert to lowercase
        email = email.strip().lower()
        
        # Remove dangerous characters
        email = re.sub(r'[<>"\']', '', email)
        
        # Basic email validation
        email_pattern = r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$'
        if not re.match(email_pattern, email):
            raise ValidationError(_("Invalid email format"))
        
        # Limit length
        if len(email) > 254:
            email = email[:254]
        
        return email
    
    @classmethod
    def sanitize_url(cls, url: str) -> str:
        """
        Sanitize URLs
        """
        if not url or not isinstance(url, str):
            return ""
        
        # Strip whitespace
        url = url.strip()
        
        # Remove dangerous protocols
        dangerous_protocols = ['javascript:', 'vbscript:', 'data:', 'file:']
        for protocol in dangerous_protocols:
            if url.lower().startswith(protocol):
                raise ValidationError(_("Dangerous URL protocol"))
        
        # Parse and validate URL
        try:
            parsed = urllib.parse.urlparse(url)
            if not parsed.scheme:
                url = 'http://' + url
                parsed = urllib.parse.urlparse(url)
            
            # Check for path traversal
            for pattern in cls.PATH_TRAVERSAL_PATTERNS:
                if re.search(pattern, parsed.path, re.IGNORECASE):
                    raise ValidationError(_("Path traversal detected"))
            
            # Reconstruct URL
            url = urllib.parse.urlunparse(parsed)
            
        except Exception as e:
            raise ValidationError(_("Invalid URL format"))
        
        # Limit length
        if len(url) > 2048:
            url = url[:2048]
        
        return url
    
    @classmethod
    def sanitize_payment_data(cls, data: Dict[str, Any]) -> Dict[str, Any]:
        """
        Sanitize payment-related data
        """
        if not isinstance(data, dict):
            return {}
        
        sanitized_data = {}
        
        for key, value in data.items():
            if not isinstance(key, str):
                continue
            
            # Sanitize key
            key = cls.sanitize_text(key, max_length=100)
            
            if isinstance(value, str):
                # Sanitize string values
                if key.lower() in ['email', 'customer_email']:
                    value = cls.sanitize_email(value)
                elif key.lower() in ['url', 'return_url', 'cancel_url']:
                    value = cls.sanitize_url(value)
                elif key.lower() in ['description', 'notes', 'metadata']:
                    value = cls.sanitize_text(value, max_length=500)
                else:
                    value = cls.sanitize_text(value, max_length=200)
            
            elif isinstance(value, (int, float)):
                # Validate numeric values
                if key.lower() in ['amount', 'price', 'total']:
                    if value < 0 or value > 1000000:  # Max $10,000
                        raise ValidationError(_("Invalid amount"))
                value = float(value)
            
            elif isinstance(value, dict):
                # Recursively sanitize nested dictionaries
                value = cls.sanitize_payment_data(value)
            
            elif isinstance(value, list):
                # Sanitize list items
                sanitized_list = []
                for item in value:
                    if isinstance(item, str):
                        sanitized_list.append(cls.sanitize_text(item, max_length=200))
                    elif isinstance(item, dict):
                        sanitized_list.append(cls.sanitize_payment_data(item))
                    else:
                        sanitized_list.append(item)
                value = sanitized_list
            
            sanitized_data[key] = value
        
        return sanitized_data
    
    @classmethod
    def sanitize_admin_input(cls, data: Dict[str, Any]) -> Dict[str, Any]:
        """
        Sanitize admin input data
        """
        if not isinstance(data, dict):
            return {}
        
        sanitized_data = {}
        
        for key, value in data.items():
            if not isinstance(key, str):
                continue
            
            # Sanitize key
            key = cls.sanitize_text(key, max_length=100)
            
            if isinstance(value, str):
                # Sanitize string values
                if key.lower() in ['email', 'user_email']:
                    value = cls.sanitize_email(value)
                elif key.lower() in ['url', 'redirect_url']:
                    value = cls.sanitize_url(value)
                elif key.lower() in ['description', 'notes', 'comments', 'reason']:
                    value = cls.sanitize_text(value, max_length=1000, allow_html=True)
                else:
                    value = cls.sanitize_text(value, max_length=500)
            
            elif isinstance(value, (int, float)):
                # Validate numeric values
                if key.lower() in ['amount', 'refund_amount']:
                    if value < 0 or value > 1000000:
                        raise ValidationError(_("Invalid amount"))
                value = float(value)
            
            elif isinstance(value, dict):
                # Recursively sanitize nested dictionaries
                value = cls.sanitize_admin_input(value)
            
            elif isinstance(value, list):
                # Sanitize list items
                sanitized_list = []
                for item in value:
                    if isinstance(item, str):
                        sanitized_list.append(cls.sanitize_text(item, max_length=500))
                    elif isinstance(item, dict):
                        sanitized_list.append(cls.sanitize_admin_input(item))
                    else:
                        sanitized_list.append(item)
                value = sanitized_list
            
            sanitized_data[key] = value
        
        return sanitized_data
    
    @classmethod
    def sanitize_query_params(cls, params: Dict[str, Any]) -> Dict[str, Any]:
        """
        Sanitize query parameters
        """
        if not isinstance(params, dict):
            return {}
        
        sanitized_params = {}
        
        for key, value in params.items():
            if not isinstance(key, str):
                continue
            
            # Sanitize key
            key = cls.sanitize_text(key, max_length=100)
            
            if isinstance(value, str):
                # Check for SQL injection patterns
                for pattern in cls.SQL_INJECTION_PATTERNS:
                    if re.search(pattern, value, re.IGNORECASE):
                        raise ValidationError(_("Suspicious input detected"))
                
                # Check for path traversal
                for pattern in cls.PATH_TRAVERSAL_PATTERNS:
                    if re.search(pattern, value, re.IGNORECASE):
                        raise ValidationError(_("Path traversal detected"))
                
                # Sanitize value
                value = cls.sanitize_text(value, max_length=200)
            
            elif isinstance(value, list):
                # Sanitize list items
                sanitized_list = []
                for item in value:
                    if isinstance(item, str):
                        # Check for dangerous patterns
                        for pattern in cls.SQL_INJECTION_PATTERNS + cls.PATH_TRAVERSAL_PATTERNS:
                            if re.search(pattern, item, re.IGNORECASE):
                                raise ValidationError(_("Suspicious input detected"))
                        sanitized_list.append(cls.sanitize_text(item, max_length=200))
                    else:
                        sanitized_list.append(item)
                value = sanitized_list
            
            sanitized_params[key] = value
        
        return sanitized_params
    
    @classmethod
    def sanitize_file_upload(cls, filename: str, content_type: str, size: int) -> tuple:
        """
        Sanitize file upload data
        """
        if not filename or not isinstance(filename, str):
            raise ValidationError(_("Invalid filename"))
        
        # Sanitize filename
        filename = cls.sanitize_text(filename, max_length=255)
        
        # Remove path traversal
        for pattern in cls.PATH_TRAVERSAL_PATTERNS:
            if re.search(pattern, filename, re.IGNORECASE):
                raise ValidationError(_("Path traversal detected"))
        
        # Remove dangerous extensions
        dangerous_extensions = ['.exe', '.bat', '.cmd', '.com', '.pif', '.scr', '.vbs', '.js', '.jar']
        filename_lower = filename.lower()
        for ext in dangerous_extensions:
            if filename_lower.endswith(ext):
                raise ValidationError(_("Dangerous file type"))
        
        # Validate content type
        allowed_types = [
            'image/jpeg', 'image/png', 'image/gif', 'image/webp',
            'application/pdf', 'text/plain', 'text/csv',
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
        ]
        
        if content_type not in allowed_types:
            raise ValidationError(_("File type not allowed"))
        
        # Validate file size (10MB max)
        max_size = 10 * 1024 * 1024  # 10MB
        if size > max_size:
            raise ValidationError(_("File too large"))
        
        return filename, content_type, size
    
    @classmethod
    def detect_suspicious_input(cls, text: str) -> bool:
        """
        Detect suspicious input patterns
        """
        if not text or not isinstance(text, str):
            return False
        
        # Check for SQL injection patterns
        for pattern in cls.SQL_INJECTION_PATTERNS:
            if re.search(pattern, text, re.IGNORECASE):
                return True
        
        # Check for path traversal patterns
        for pattern in cls.PATH_TRAVERSAL_PATTERNS:
            if re.search(pattern, text, re.IGNORECASE):
                return True
        
        # Check for dangerous HTML patterns
        for pattern in cls.DANGEROUS_PATTERNS:
            if re.search(pattern, text, re.IGNORECASE):
                return True
        
        return False
    
    @classmethod
    def log_suspicious_input(cls, text: str, source: str, user_id: int = None):
        """
        Log suspicious input for security monitoring
        """
        from .audit_logging import log_security_violation
        
        log_security_violation(
            f"Suspicious input detected from {source}",
            user_id=user_id,
            severity='medium',
            metadata={
                'source': source,
                'input_length': len(text),
                'input_preview': text[:100] + '...' if len(text) > 100 else text
            }
        )


def sanitize_request_data(request_data: Dict[str, Any], data_type: str = 'general') -> Dict[str, Any]:
    """
    Sanitize request data based on type
    """
    try:
        if data_type == 'payment':
            return InputSanitizer.sanitize_payment_data(request_data)
        elif data_type == 'admin':
            return InputSanitizer.sanitize_admin_input(request_data)
        elif data_type == 'query':
            return InputSanitizer.sanitize_query_params(request_data)
        else:
            # General sanitization
            sanitized_data = {}
            for key, value in request_data.items():
                if isinstance(value, str):
                    sanitized_data[key] = InputSanitizer.sanitize_text(value)
                elif isinstance(value, dict):
                    sanitized_data[key] = sanitize_request_data(value, data_type)
                else:
                    sanitized_data[key] = value
            return sanitized_data
    except ValidationError as e:
        logger.warning(f"Input sanitization failed: {e}")
        raise
    except Exception as e:
        logger.error(f"Unexpected error during input sanitization: {e}")
        raise ValidationError(_("Input sanitization failed"))


def validate_and_sanitize_input(data: Any, field_type: str = 'text', **kwargs) -> Any:
    """
    Validate and sanitize input based on field type
    """
    try:
        if field_type == 'email':
            return InputSanitizer.sanitize_email(data)
        elif field_type == 'url':
            return InputSanitizer.sanitize_url(data)
        elif field_type == 'html':
            return InputSanitizer.sanitize_html(data)
        elif field_type == 'text':
            return InputSanitizer.sanitize_text(data, **kwargs)
        elif field_type == 'file':
            return InputSanitizer.sanitize_file_upload(**kwargs)
        else:
            return InputSanitizer.sanitize_text(data)
    except ValidationError as e:
        logger.warning(f"Input validation failed for {field_type}: {e}")
        raise
    except Exception as e:
        logger.error(f"Unexpected error during input validation: {e}")
        raise ValidationError(_("Input validation failed"))
