#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Cleanup Sessions Django management command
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
Management command to cleanup expired and old sessions
"""
from django.core.management.base import BaseCommand  # pyright: ignore[reportMissingImports]
from django.utils import timezone  # pyright: ignore[reportMissingImports]
from apps.accounts.session_management import SessionManager


class Command(BaseCommand):
    help = 'Clean up expired and old sessions'

    def add_arguments(self, parser):
        parser.add_argument(
            '--admin-only',
            action='store_true',
            help='Only clean up expired admin sessions',
        )
        parser.add_argument(
            '--dry-run',
            action='store_true',
            help='Show what would be cleaned up without actually doing it',
        )

    def handle(self, *args, **options):
        if options['dry_run']:
            self.stdout.write("DRY RUN MODE - No sessions will be deleted")
            self.stdout.write("=" * 50)
        
        # Get session statistics
        stats = SessionManager.get_session_statistics()
        
        self.stdout.write("Session Statistics:")
        self.stdout.write(f"  Total active sessions: {stats.get('total_active_sessions', 0)}")
        self.stdout.write(f"  Admin sessions: {stats.get('admin_sessions', 0)}")
        self.stdout.write(f"  Expired admin sessions: {stats.get('expired_admin_sessions', 0)}")
        self.stdout.write(f"  Valid admin sessions: {stats.get('valid_admin_sessions', 0)}")
        self.stdout.write("")
        
        if options['admin_only']:
            # Clean up only expired admin sessions
            if options['dry_run']:
                self.stdout.write(f"Would clean up {stats.get('expired_admin_sessions', 0)} expired admin sessions")
            else:
                cleaned_count = SessionManager.cleanup_old_admin_sessions()
                self.stdout.write(f"Cleaned up {cleaned_count} expired admin sessions")
        else:
            # Clean up all expired sessions
            if options['dry_run']:
                from django.contrib.sessions.models import Session  # pyright: ignore[reportMissingImports]
                expired_count = Session.objects.filter(expire_date__lt=timezone.now()).count()
                self.stdout.write(f"Would clean up {expired_count} expired sessions")
                self.stdout.write(f"Would clean up {stats.get('expired_admin_sessions', 0)} expired admin sessions")
            else:
                # Clean up expired sessions
                expired_count = SessionManager.cleanup_expired_sessions()
                self.stdout.write(f"Cleaned up {expired_count} expired sessions")
                
                # Clean up expired admin sessions
                admin_count = SessionManager.cleanup_old_admin_sessions()
                self.stdout.write(f"Cleaned up {admin_count} expired admin sessions")
        
        # Show final statistics
        if not options['dry_run']:
            self.stdout.write("")
            self.stdout.write("Final Statistics:")
            final_stats = SessionManager.get_session_statistics()
            self.stdout.write(f"  Total active sessions: {final_stats.get('total_active_sessions', 0)}")
            self.stdout.write(f"  Admin sessions: {final_stats.get('admin_sessions', 0)}")
            self.stdout.write(f"  Valid admin sessions: {final_stats.get('valid_admin_sessions', 0)}")
        
        self.stdout.write(self.style.SUCCESS("Session cleanup completed!"))
