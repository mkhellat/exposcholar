#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Setup Admin Roles Django management command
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
Management command to set up admin roles and permissions
"""
from django.core.management.base import BaseCommand
from django.contrib.auth.models import Group, Permission
from django.contrib.contenttypes.models import ContentType
from apps.accounts.models import CustomUser


class Command(BaseCommand):
    help = 'Set up admin roles and permissions for the ExpoScholar system'

    def add_arguments(self, parser):
        parser.add_argument(
            '--reset',
            action='store_true',
            help='Reset all groups and permissions (removes existing groups)',
        )

    def handle(self, *args, **options):
        if options['reset']:
            self.stdout.write("Resetting admin roles...")
            # Remove existing custom groups
            Group.objects.filter(name__in=[
                'Payment Admins',
                'Analytics Admins', 
                'Subscription Admins',
                'System Admins',
                'Read-Only Admins'
            ]).delete()
            self.stdout.write(self.style.WARNING("Existing admin groups removed."))

        # Get the content type for CustomUser
        user_ct = ContentType.objects.get_for_model(CustomUser)
        
        # Get all custom permissions
        permissions = Permission.objects.filter(content_type=user_ct)
        
        # Create admin groups with specific permissions
        self.create_payment_admin_group(permissions)
        self.create_analytics_admin_group(permissions)
        self.create_subscription_admin_group(permissions)
        self.create_system_admin_group(permissions)
        self.create_readonly_admin_group(permissions)
        
        self.stdout.write(self.style.SUCCESS("Admin roles setup complete!"))

    def create_payment_admin_group(self, permissions):
        """Create Payment Admins group with payment-related permissions"""
        group, created = Group.objects.get_or_create(name='Payment Admins')
        
        payment_permissions = permissions.filter(codename__in=[
            'can_manage_payments',
            'can_approve_payments',
            'can_reject_payments',
            'can_process_refunds',
            'can_view_payment_details',
            'can_access_admin_dashboard',
        ])
        
        group.permissions.set(payment_permissions)
        
        if created:
            self.stdout.write("✓ Created 'Payment Admins' group")
        else:
            self.stdout.write("✓ Updated 'Payment Admins' group")
        
        self.stdout.write(f"  - Assigned {payment_permissions.count()} permissions")

    def create_analytics_admin_group(self, permissions):
        """Create Analytics Admins group with analytics permissions"""
        group, created = Group.objects.get_or_create(name='Analytics Admins')
        
        analytics_permissions = permissions.filter(codename__in=[
            'can_view_payment_analytics',
            'can_view_fraud_detection',
            'can_export_payment_data',
            'can_view_subscription_analytics',
            'can_access_admin_dashboard',
        ])
        
        group.permissions.set(analytics_permissions)
        
        if created:
            self.stdout.write("✓ Created 'Analytics Admins' group")
        else:
            self.stdout.write("✓ Updated 'Analytics Admins' group")
        
        self.stdout.write(f"  - Assigned {analytics_permissions.count()} permissions")

    def create_subscription_admin_group(self, permissions):
        """Create Subscription Admins group with subscription permissions"""
        group, created = Group.objects.get_or_create(name='Subscription Admins')
        
        subscription_permissions = permissions.filter(codename__in=[
            'can_manage_subscriptions',
            'can_modify_subscription_plans',
            'can_view_subscription_analytics',
            'can_access_admin_dashboard',
        ])
        
        group.permissions.set(subscription_permissions)
        
        if created:
            self.stdout.write("✓ Created 'Subscription Admins' group")
        else:
            self.stdout.write("✓ Updated 'Subscription Admins' group")
        
        self.stdout.write(f"  - Assigned {subscription_permissions.count()} permissions")

    def create_system_admin_group(self, permissions):
        """Create System Admins group with system administration permissions"""
        group, created = Group.objects.get_or_create(name='System Admins')
        
        system_permissions = permissions.filter(codename__in=[
            'can_manage_user_accounts',
            'can_view_system_logs',
            'can_access_admin_dashboard',
            'can_manage_payments',
            'can_view_payment_analytics',
            'can_manage_subscriptions',
        ])
        
        group.permissions.set(system_permissions)
        
        if created:
            self.stdout.write("✓ Created 'System Admins' group")
        else:
            self.stdout.write("✓ Updated 'System Admins' group")
        
        self.stdout.write(f"  - Assigned {system_permissions.count()} permissions")

    def create_readonly_admin_group(self, permissions):
        """Create Read-Only Admins group with view-only permissions"""
        group, created = Group.objects.get_or_create(name='Read-Only Admins')
        
        readonly_permissions = permissions.filter(codename__in=[
            'can_view_payment_analytics',
            'can_view_subscription_analytics',
            'can_view_payment_details',
            'can_access_admin_dashboard',
        ])
        
        group.permissions.set(readonly_permissions)
        
        if created:
            self.stdout.write("✓ Created 'Read-Only Admins' group")
        else:
            self.stdout.write("✓ Updated 'Read-Only Admins' group")
        
        self.stdout.write(f"  - Assigned {readonly_permissions.count()} permissions")

    def show_usage_instructions(self):
        """Display usage instructions for the admin roles"""
        self.stdout.write("\n" + "="*60)
        self.stdout.write(self.style.SUCCESS("ADMIN ROLES SETUP COMPLETE"))
        self.stdout.write("="*60)
        
        self.stdout.write("\nAvailable Admin Groups:")
        self.stdout.write("1. Payment Admins - Can manage payments, approve/reject, process refunds")
        self.stdout.write("2. Analytics Admins - Can view analytics, fraud detection, export data")
        self.stdout.write("3. Subscription Admins - Can manage subscriptions and plans")
        self.stdout.write("4. System Admins - Full system access (except superuser functions)")
        self.stdout.write("5. Read-Only Admins - View-only access to analytics and details")
        
        self.stdout.write("\nTo assign users to groups:")
        self.stdout.write("1. Go to Django Admin: /admin/auth/group/")
        self.stdout.write("2. Select a group and add users")
        self.stdout.write("3. Or use: python manage.py shell")
        self.stdout.write("   >>> from django.contrib.auth.models import Group")
        self.stdout.write("   >>> group = Group.objects.get(name='Payment Admins')")
        self.stdout.write("   >>> user.groups.add(group)")
        
        self.stdout.write("\nTo check user permissions:")
        self.stdout.write(">>> user.has_perm('accounts.can_manage_payments')")
        self.stdout.write(">>> user.get_group_permissions()")
        
        self.stdout.write("\n" + "="*60)
