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
