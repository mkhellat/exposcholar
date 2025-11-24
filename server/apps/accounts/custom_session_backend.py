#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Custom Session Backend module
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
Custom session server that preserves admin session data
"""
from django.contrib.sessions.backends.db import SessionStore as DatabaseSessionStore
from django.contrib.sessions.models import Session
from django.conf import settings
import logging

logger = logging.getLogger(__name__)


class SessionStore(DatabaseSessionStore):
    """
    Custom session store that preserves admin session data
    """
    
    def save(self, must_create=False):
        """
        Save session data while preserving admin fields
        """
        try:
            # Get current session data
            session_data = self._get_session(no_load=must_create)
            
            # If this is an existing session, preserve admin data
            if not must_create and self.session_key:
                try:
                    existing_session = Session.objects.get(session_key=self.session_key)
                    existing_data = existing_session.get_decoded()
                    
                    # Preserve admin session fields
                    if existing_data.get('is_admin'):
                        session_data['is_admin'] = existing_data['is_admin']
                    if existing_data.get('admin_timeout'):
                        session_data['admin_timeout'] = existing_data['admin_timeout']
                    if existing_data.get('admin_login_time'):
                        session_data['admin_login_time'] = existing_data['admin_login_time']
                    
                except Session.DoesNotExist:
                    pass
            
            # Call parent save method
            super().save(must_create)
            
        except Exception as e:
            logger.error(f"Error in custom session save: {e}")
            # Fall back to parent save method
            super().save(must_create)
    
    def _get_session(self, no_load=False):
        """
        Get session data, ensuring admin fields are preserved
        """
        session_data = super()._get_session(no_load)
        
        # If this is an existing session, ensure admin data is preserved
        if not no_load and self.session_key:
            try:
                existing_session = Session.objects.get(session_key=self.session_key)
                existing_data = existing_session.get_decoded()
                
                # Preserve admin session fields if they exist
                if existing_data.get('is_admin') and 'is_admin' not in session_data:
                    session_data['is_admin'] = existing_data['is_admin']
                if existing_data.get('admin_timeout') and 'admin_timeout' not in session_data:
                    session_data['admin_timeout'] = existing_data['admin_timeout']
                if existing_data.get('admin_login_time') and 'admin_login_time' not in session_data:
                    session_data['admin_login_time'] = existing_data['admin_login_time']
                    
            except Session.DoesNotExist:
                pass
        
        return session_data
