#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Admin Signals module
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
Admin signals for handling Django admin login/logout
"""
from django.contrib.auth.signals import user_logged_in, user_logged_out  # pyright: ignore[reportMissingImports]
from django.dispatch import receiver  # pyright: ignore[reportMissingImports]
from django.contrib.auth import get_user_model  # pyright: ignore[reportMissingImports]
from django.conf import settings  # pyright: ignore[reportMissingImports]
import logging

logger = logging.getLogger(__name__)
User = get_user_model()


@receiver(user_logged_in)
def create_admin_session_on_login(sender, request, user, **kwargs):
    """
    Mark user for admin session creation when they log into Django admin
    """
    # Check if this is an admin login (user has admin privileges)
    if user.is_staff or user.is_superuser:
        # Mark this request for admin session creation
        # The actual creation will happen in middleware after Django's session handling
        request._needs_admin_session = True
        request._admin_user = user


@receiver(user_logged_out)
def cleanup_admin_session_on_logout(sender, request, user, **kwargs):
    """
    Clean up admin session when user logs out
    """
    if user and (user.is_staff or user.is_superuser):
        try:
            from .session_management import SessionManager
            
            # Terminate admin session
            if request.session.session_key:
                SessionManager.terminate_session(
                    request.session.session_key, 
                    "Admin logout"
                )
                logger.info(f"Admin session terminated for user {user.email}")
                
        except Exception as e:
            logger.error(f"Error cleaning up admin session on logout: {e}")
