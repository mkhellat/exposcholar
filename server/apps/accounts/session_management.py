#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Session Management module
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
Session management utilities for ExpoScholar
Comprehensive session security, monitoring, and cleanup
"""
import time
import logging
from datetime import datetime, timedelta
from typing import Dict, List, Optional, Tuple
from django.contrib.sessions.models import Session  # pyright: ignore[reportMissingImports]
from django.contrib.auth import get_user_model  # pyright: ignore[reportMissingImports]
from django.conf import settings  # pyright: ignore[reportMissingImports]
from django.utils import timezone  # pyright: ignore[reportMissingImports]
from django.core.cache import cache  # pyright: ignore[reportMissingImports]
from django.db import transaction  # pyright: ignore[reportMissingImports]

logger = logging.getLogger(__name__)

User = get_user_model()


class SessionManager:
    """
    Comprehensive session management for security and monitoring
    """
    
    @staticmethod
    def get_active_sessions(user: User) -> List[Session]:
        """Get all active sessions for a user"""
        try:
            # Get all sessions for the user
            sessions = []
            for session in Session.objects.filter(expire_date__gt=timezone.now()):
                session_data = session.get_decoded()
                if session_data.get('_auth_user_id') == str(user.id):
                    sessions.append(session)
            return sessions
        except Exception as e:
            logger.error(f"Error getting active sessions for user {user.id}: {e}")
            return []
    
    @staticmethod
    def get_session_info(session_key: str) -> Optional[Dict]:
        """Get detailed information about a session"""
        try:
            session = Session.objects.get(session_key=session_key)
            session_data = session.get_decoded()
            
            return {
                'session_key': session_key,
                'user_id': session_data.get('_auth_user_id'),
                'created': session.created,
                'expires': session.expire_date,
                'last_activity': session_data.get('last_activity'),
                'ip_address': session_data.get('ip_address'),
                'user_agent': session_data.get('user_agent'),
                'is_admin': session_data.get('is_admin', False),
                'admin_timeout': session_data.get('admin_timeout'),
            }
        except Session.DoesNotExist:
            return None
        except Exception as e:
            logger.error(f"Error getting session info for {session_key}: {e}")
            return None
    
    @staticmethod
    def update_session_activity(session_key: str, ip_address: str = None, user_agent: str = None) -> bool:
        """Update session activity timestamp and metadata"""
        try:
            session = Session.objects.get(session_key=session_key)
            session_data = session.get_decoded()
            
            # Preserve admin session data
            is_admin = session_data.get('is_admin', False)
            admin_timeout = session_data.get('admin_timeout')
            admin_login_time = session_data.get('admin_login_time')
            
            # Update activity timestamp
            session_data['last_activity'] = timezone.now().isoformat()
            
            # Update IP and user agent if provided
            if ip_address:
                session_data['ip_address'] = ip_address
            if user_agent:
                session_data['user_agent'] = user_agent
            
            # Restore admin session data if it was present
            if is_admin:
                session_data['is_admin'] = is_admin
            if admin_timeout:
                session_data['admin_timeout'] = admin_timeout
            if admin_login_time:
                session_data['admin_login_time'] = admin_login_time
            
            # Save updated session data
            session.session_data = Session.objects.encode(session_data)
            session.save()
            
            return True
        except Session.DoesNotExist:
            return False
        except Exception as e:
            logger.error(f"Error updating session activity for {session_key}: {e}")
            return False
    
    @staticmethod
    def create_admin_session(session_key: str, user: User, ip_address: str = None, user_agent: str = None) -> bool:
        """Create an admin session with enhanced security"""
        try:
            session = Session.objects.get(session_key=session_key)
            session_data = session.get_decoded()
            
            # Set admin session metadata (convert datetime to ISO string for JSON serialization)
            session_data['is_admin'] = True
            session_data['admin_timeout'] = (timezone.now() + timedelta(seconds=settings.ADMIN_SESSION_TIMEOUT)).isoformat()
            session_data['last_activity'] = timezone.now().isoformat()
            session_data['ip_address'] = ip_address
            session_data['user_agent'] = user_agent
            session_data['admin_login_time'] = timezone.now().isoformat()
            
            # Save updated session data
            session.session_data = Session.objects.encode(session_data)
            session.save()
            
            # Log admin session creation
            from .audit_logging import log_admin_login
            log_admin_login(
                user,
                ip_address=ip_address,
                user_agent=user_agent
            )
            
            return True
        except Session.DoesNotExist:
            return False
        except Exception as e:
            logger.error(f"Error creating admin session for {session_key}: {e}")
            return False
    
    @staticmethod
    def extend_admin_session(session_key: str, user: User) -> bool:
        """Extend admin session timeout"""
        try:
            session = Session.objects.get(session_key=session_key)
            session_data = session.get_decoded()
            
            if not session_data.get('is_admin'):
                return False
            
            # Extend admin timeout (convert datetime to ISO string for JSON serialization)
            session_data['admin_timeout'] = (timezone.now() + timedelta(seconds=settings.ADMIN_SESSION_TIMEOUT)).isoformat()
            session_data['last_activity'] = timezone.now().isoformat()
            
            # Save updated session data
            session.session_data = Session.objects.encode(session_data)
            session.save()
            
            return True
        except Session.DoesNotExist:
            return False
        except Exception as e:
            logger.error(f"Error extending admin session for {session_key}: {e}")
            return False
    
    @staticmethod
    def is_admin_session_valid(session_key: str) -> bool:
        """Check if admin session is still valid"""
        try:
            session = Session.objects.get(session_key=session_key)
            session_data = session.get_decoded()
            
            if not session_data.get('is_admin'):
                return False
            
            admin_timeout = session_data.get('admin_timeout')
            if not admin_timeout:
                return False
            
            # Check if admin timeout has passed (convert ISO string back to datetime)
            from datetime import datetime
            admin_timeout_dt = datetime.fromisoformat(admin_timeout.replace('Z', '+00:00'))
            if timezone.now() > admin_timeout_dt:
                return False
            
            return True
        except Session.DoesNotExist:
            return False
        except Exception as e:
            logger.error(f"Error checking admin session validity for {session_key}: {e}")
            return False
    
    @staticmethod
    def get_admin_session_warning_time(session_key: str) -> Optional[datetime]:
        """Get the time when admin session warning should be shown"""
        try:
            session = Session.objects.get(session_key=session_key)
            session_data = session.get_decoded()
            
            if not session_data.get('is_admin'):
                return None
            
            admin_timeout = session_data.get('admin_timeout')
            if not admin_timeout:
                return None
            
            # Return warning time (5 minutes before timeout)
            return admin_timeout - timedelta(seconds=settings.ADMIN_SESSION_WARNING)
        except Session.DoesNotExist:
            return None
        except Exception as e:
            logger.error(f"Error getting admin session warning time for {session_key}: {e}")
            return None
    
    @staticmethod
    def terminate_session(session_key: str, reason: str = "Manual termination") -> bool:
        """Terminate a specific session"""
        try:
            session = Session.objects.get(session_key=session_key)
            session_data = session.get_decoded()
            
            # Log session termination
            user_id = session_data.get('_auth_user_id')
            if user_id:
                try:
                    user = User.objects.get(id=user_id)
                    from .audit_logging import log_admin_logout
                    log_admin_logout(
                        user
                    )
                except User.DoesNotExist:
                    pass
            
            # Delete the session
            session.delete()
            
            return True
        except Session.DoesNotExist:
            return False
        except Exception as e:
            logger.error(f"Error terminating session {session_key}: {e}")
            return False
    
    @staticmethod
    def terminate_user_sessions(user: User, keep_current: str = None) -> int:
        """Terminate all sessions for a user except the current one"""
        try:
            terminated_count = 0
            for session in SessionManager.get_active_sessions(user):
                if keep_current and session.session_key == keep_current:
                    continue
                
                if SessionManager.terminate_session(session.session_key, "User session cleanup"):
                    terminated_count += 1
            
            return terminated_count
        except Exception as e:
            logger.error(f"Error terminating user sessions for {user.id}: {e}")
            return 0
    
    @staticmethod
    def cleanup_expired_sessions() -> int:
        """Clean up expired sessions"""
        try:
            expired_sessions = Session.objects.filter(expire_date__lt=timezone.now())
            count = expired_sessions.count()
            expired_sessions.delete()
            
            logger.info(f"Cleaned up {count} expired sessions")
            return count
        except Exception as e:
            logger.error(f"Error cleaning up expired sessions: {e}")
            return 0
    
    @staticmethod
    def cleanup_old_admin_sessions() -> int:
        """Clean up old admin sessions that have exceeded timeout"""
        try:
            count = 0
            for session in Session.objects.filter(expire_date__gt=timezone.now()):
                session_data = session.get_decoded()
                
                if session_data.get('is_admin'):
                    admin_timeout = session_data.get('admin_timeout')
                    if admin_timeout and timezone.now() > admin_timeout:
                        session.delete()
                        count += 1
            
            logger.info(f"Cleaned up {count} expired admin sessions")
            return count
        except Exception as e:
            logger.error(f"Error cleaning up old admin sessions: {e}")
            return 0
    
    @staticmethod
    def get_session_statistics() -> Dict:
        """Get comprehensive session statistics"""
        try:
            total_sessions = Session.objects.filter(expire_date__gt=timezone.now()).count()
            admin_sessions = 0
            expired_admin_sessions = 0
            
            for session in Session.objects.filter(expire_date__gt=timezone.now()):
                session_data = session.get_decoded()
                if session_data.get('is_admin'):
                    admin_sessions += 1
                    admin_timeout = session_data.get('admin_timeout')
                    if admin_timeout and timezone.now() > admin_timeout:
                        expired_admin_sessions += 1
            
            return {
                'total_active_sessions': total_sessions,
                'admin_sessions': admin_sessions,
                'expired_admin_sessions': expired_admin_sessions,
                'valid_admin_sessions': admin_sessions - expired_admin_sessions,
                'cleanup_needed': expired_admin_sessions > 0
            }
        except Exception as e:
            logger.error(f"Error getting session statistics: {e}")
            return {}
    
    @staticmethod
    def detect_suspicious_activity(user: User, ip_address: str, user_agent: str) -> bool:
        """Detect suspicious session activity"""
        try:
            active_sessions = SessionManager.get_active_sessions(user)
            
            # Check for multiple IP addresses
            ip_addresses = set()
            user_agents = set()
            
            for session in active_sessions:
                session_data = session.get_decoded()
                if session_data.get('ip_address'):
                    ip_addresses.add(session_data['ip_address'])
                if session_data.get('user_agent'):
                    user_agents.add(session_data['user_agent'])
            
            # Add current session data
            ip_addresses.add(ip_address)
            user_agents.add(user_agent)
            
            # Suspicious if more than 3 different IPs or user agents
            if len(ip_addresses) > 3 or len(user_agents) > 3:
                from .audit_logging import log_security_violation
                log_security_violation(
                    f"Suspicious session activity detected for user {user.email}",
                    user=user,
                    severity='high',
                    metadata={
                        'ip_addresses': list(ip_addresses),
                        'user_agents': list(user_agents),
                        'session_count': len(active_sessions)
                    }
                )
                return True
            
            return False
        except Exception as e:
            logger.error(f"Error detecting suspicious activity for user {user.id}: {e}")
            return False


class SessionSecurityMiddleware:
    """
    Middleware for session security and monitoring
    """
    
    def __init__(self, get_response):
        self.get_response = get_response
    
    def __call__(self, request):
        # Update session activity
        if request.user.is_authenticated and request.session.session_key:
            SessionManager.update_session_activity(
                request.session.session_key,
                ip_address=request.META.get('REMOTE_ADDR'),
                user_agent=request.META.get('HTTP_USER_AGENT')
            )
            
            # Check for suspicious activity
            SessionManager.detect_suspicious_activity(
                request.user,
                request.META.get('REMOTE_ADDR'),
                request.META.get('HTTP_USER_AGENT')
            )
        
        response = self.get_response(request)
        
        # Create admin session if needed (after Django's session handling is complete)
        if hasattr(request, '_needs_admin_session') and request._needs_admin_session:
            try:
                if request.session.session_key and hasattr(request, '_admin_user'):
                    SessionManager.create_admin_session(
                        request.session.session_key,
                        request._admin_user,
                        ip_address=request.META.get('REMOTE_ADDR'),
                        user_agent=request.META.get('HTTP_USER_AGENT')
                    )
            except Exception as e:
                logger.error(f"Error creating admin session after response: {e}")
        
        # Add security headers
        response['X-Content-Type-Options'] = 'nosniff'
        response['X-Frame-Options'] = 'DENY'
        response['X-XSS-Protection'] = '1; mode=block'
        
        return response


def get_session_context(request) -> Dict:
    """Get session context for templates"""
    context = {}
    
    if request.user.is_authenticated and request.session.session_key:
        session_info = SessionManager.get_session_info(request.session.session_key)
        if session_info:
            context.update({
                'session_expires': session_info['expires'],
                'is_admin_session': session_info['is_admin'],
                'admin_timeout': session_info['admin_timeout'],
                'last_activity': session_info['last_activity'],
            })
            
            # Check if admin session warning should be shown
            if session_info['is_admin']:
                warning_time = SessionManager.get_admin_session_warning_time(request.session.session_key)
                if warning_time and timezone.now() >= warning_time:
                    context['admin_session_warning'] = True
                    context['admin_session_warning_time'] = warning_time
    
    return context
