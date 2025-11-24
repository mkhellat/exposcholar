#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Session Stats Django management command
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
Management command to show session statistics and monitoring
"""
from django.core.management.base import BaseCommand
from django.contrib.sessions.models import Session
from django.contrib.auth import get_user_model
from django.utils import timezone
from apps.accounts.session_management import SessionManager

User = get_user_model()


class Command(BaseCommand):
    help = 'Show session statistics and monitoring information'

    def add_arguments(self, parser):
        parser.add_argument(
            '--user',
            type=str,
            help='Show sessions for a specific user (email)',
        )
        parser.add_argument(
            '--detailed',
            action='store_true',
            help='Show detailed session information',
        )

    def handle(self, *args, **options):
        self.stdout.write("Session Statistics and Monitoring")
        self.stdout.write("=" * 50)
        
        # Get overall statistics
        stats = SessionManager.get_session_statistics()
        
        self.stdout.write("Overall Statistics:")
        self.stdout.write(f"  Total active sessions: {stats.get('total_active_sessions', 0)}")
        self.stdout.write(f"  Admin sessions: {stats.get('admin_sessions', 0)}")
        self.stdout.write(f"  Expired admin sessions: {stats.get('expired_admin_sessions', 0)}")
        self.stdout.write(f"  Valid admin sessions: {stats.get('valid_admin_sessions', 0)}")
        self.stdout.write("")
        
        # Show specific user sessions
        if options['user']:
            try:
                user = User.objects.get(email=options['user'])
                self.stdout.write(f"Sessions for user: {user.email}")
                self.stdout.write("-" * 30)
                
                active_sessions = SessionManager.get_active_sessions(user)
                self.stdout.write(f"Active sessions: {len(active_sessions)}")
                
                if options['detailed']:
                    for session in active_sessions:
                        session_info = SessionManager.get_session_info(session.session_key)
                        if session_info:
                            self.stdout.write(f"  Session: {session.session_key[:8]}...")
                            self.stdout.write(f"    Created: {session_info['created']}")
                            self.stdout.write(f"    Expires: {session_info['expires']}")
                            self.stdout.write(f"    Last Activity: {session_info['last_activity']}")
                            self.stdout.write(f"    IP Address: {session_info['ip_address']}")
                            self.stdout.write(f"    Is Admin: {session_info['is_admin']}")
                            if session_info['is_admin']:
                                self.stdout.write(f"    Admin Timeout: {session_info['admin_timeout']}")
                            self.stdout.write("")
                
            except User.DoesNotExist:
                self.stdout.write(self.style.ERROR(f"User {options['user']} not found"))
                return
        
        # Show recent sessions
        if options['detailed']:
            self.stdout.write("Recent Sessions (last 10):")
            self.stdout.write("-" * 30)
            
            recent_sessions = Session.objects.filter(
                expire_date__gt=timezone.now()
            ).order_by('-created')[:10]
            
            for session in recent_sessions:
                session_info = SessionManager.get_session_info(session.session_key)
                if session_info:
                    user_email = "Unknown"
                    if session_info['user_id']:
                        try:
                            user = User.objects.get(id=session_info['user_id'])
                            user_email = user.email
                        except User.DoesNotExist:
                            pass
                    
                    self.stdout.write(f"  {session.session_key[:8]}... | {user_email} | {session_info['created']}")
                    if session_info['is_admin']:
                        self.stdout.write(f"    Admin session - Timeout: {session_info['admin_timeout']}")
        
        # Show cleanup recommendations
        if stats.get('expired_admin_sessions', 0) > 0:
            self.stdout.write("")
            self.stdout.write(self.style.WARNING("Cleanup Recommendations:"))
            self.stdout.write(f"  - {stats['expired_admin_sessions']} expired admin sessions need cleanup")
            self.stdout.write("  - Run: python manage.py cleanup_sessions --admin-only")
        
        # Show security recommendations
        total_sessions = stats.get('total_active_sessions', 0)
        if total_sessions > 1000:
            self.stdout.write("")
            self.stdout.write(self.style.WARNING("Security Recommendations:"))
            self.stdout.write("  - High number of active sessions detected")
            self.stdout.write("  - Consider implementing session limits per user")
            self.stdout.write("  - Monitor for suspicious activity")
        
        self.stdout.write("")
        self.stdout.write(self.style.SUCCESS("Session statistics completed!"))
