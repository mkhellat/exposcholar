#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Sanitize Data Django management command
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
Management command to sanitize existing data in the database
"""
from django.core.management.base import BaseCommand  # pyright: ignore[reportMissingImports]
from django.contrib.auth import get_user_model
from apps.accounts.models import Subscription, SubscriptionPayment, SubscriptionPlan
from apps.accounts.input_sanitization import InputSanitizer

User = get_user_model()


class Command(BaseCommand):
    help = 'Sanitize existing data in the database'

    def add_arguments(self, parser):
        parser.add_argument(
            '--dry-run',
            action='store_true',
            help='Show what would be sanitized without actually doing it',
        )
        parser.add_argument(
            '--model',
            type=str,
            help='Sanitize specific model (User, Subscription, Payment, Plan)',
        )

    def handle(self, *args, **options):
        if options['dry_run']:
            self.stdout.write("DRY RUN MODE - No data will be modified")
            self.stdout.write("=" * 50)
        
        model = options.get('model', '').lower()
        
        if not model or model == 'user':
            self.sanitize_users(options['dry_run'])
        
        if not model or model == 'subscription':
            self.sanitize_subscriptions(options['dry_run'])
        
        if not model or model == 'payment':
            self.sanitize_payments(options['dry_run'])
        
        if not model or model == 'plan':
            self.sanitize_plans(options['dry_run'])
        
        self.stdout.write(self.style.SUCCESS("Data sanitization completed!"))

    def sanitize_users(self, dry_run=False):
        """Sanitize user data"""
        self.stdout.write("Sanitizing User data...")
        
        users = User.objects.all()
        sanitized_count = 0
        
        for user in users:
            changes = []
            
            # Sanitize email
            if user.email:
                try:
                    sanitized_email = InputSanitizer.sanitize_email(user.email)
                    if sanitized_email != user.email:
                        changes.append(f"Email: {user.email} -> {sanitized_email}")
                        if not dry_run:
                            user.email = sanitized_email
                except Exception as e:
                    self.stdout.write(f"  Error sanitizing email for user {user.id}: {e}")
            
            # Sanitize first_name
            if user.first_name:
                try:
                    sanitized_first_name = InputSanitizer.sanitize_text(user.first_name)
                    if sanitized_first_name != user.first_name:
                        changes.append(f"First name: {user.first_name} -> {sanitized_first_name}")
                        if not dry_run:
                            user.first_name = sanitized_first_name
                except Exception as e:
                    self.stdout.write(f"  Error sanitizing first_name for user {user.id}: {e}")
            
            # Sanitize last_name
            if user.last_name:
                try:
                    sanitized_last_name = InputSanitizer.sanitize_text(user.last_name)
                    if sanitized_last_name != user.last_name:
                        changes.append(f"Last name: {user.last_name} -> {sanitized_last_name}")
                        if not dry_run:
                            user.last_name = sanitized_last_name
                except Exception as e:
                    self.stdout.write(f"  Error sanitizing last_name for user {user.id}: {e}")
            
            if changes:
                sanitized_count += 1
                self.stdout.write(f"  User {user.id} ({user.email}):")
                for change in changes:
                    self.stdout.write(f"    {change}")
                
                if not dry_run:
                    user.save()
        
        self.stdout.write(f"  Sanitized {sanitized_count} users")
        self.stdout.write("")

    def sanitize_subscriptions(self, dry_run=False):
        """Sanitize subscription data"""
        self.stdout.write("Sanitizing Subscription data...")
        
        subscriptions = Subscription.objects.all()
        sanitized_count = 0
        
        for subscription in subscriptions:
            changes = []
            
            # Sanitize notes if any
            if hasattr(subscription, 'notes') and subscription.notes:
                try:
                    sanitized_notes = InputSanitizer.sanitize_text(subscription.notes)
                    if sanitized_notes != subscription.notes:
                        changes.append(f"Notes: {subscription.notes} -> {sanitized_notes}")
                        if not dry_run:
                            subscription.notes = sanitized_notes
                except Exception as e:
                    self.stdout.write(f"  Error sanitizing notes for subscription {subscription.id}: {e}")
            
            if changes:
                sanitized_count += 1
                self.stdout.write(f"  Subscription {subscription.id}:")
                for change in changes:
                    self.stdout.write(f"    {change}")
                
                if not dry_run:
                    subscription.save()
        
        self.stdout.write(f"  Sanitized {sanitized_count} subscriptions")
        self.stdout.write("")

    def sanitize_payments(self, dry_run=False):
        """Sanitize payment data"""
        self.stdout.write("Sanitizing Payment data...")
        
        payments = SubscriptionPayment.objects.all()
        sanitized_count = 0
        
        for payment in payments:
            changes = []
            
            # Sanitize description
            if payment.description:
                try:
                    sanitized_description = InputSanitizer.sanitize_text(payment.description)
                    if sanitized_description != payment.description:
                        changes.append(f"Description: {payment.description} -> {sanitized_description}")
                        if not dry_run:
                            payment.description = sanitized_description
                except Exception as e:
                    self.stdout.write(f"  Error sanitizing description for payment {payment.id}: {e}")
            
            # Sanitize refund_reason
            if payment.refund_reason:
                try:
                    sanitized_refund_reason = InputSanitizer.sanitize_text(payment.refund_reason)
                    if sanitized_refund_reason != payment.refund_reason:
                        changes.append(f"Refund reason: {payment.refund_reason} -> {sanitized_refund_reason}")
                        if not dry_run:
                            payment.refund_reason = sanitized_refund_reason
                except Exception as e:
                    self.stdout.write(f"  Error sanitizing refund_reason for payment {payment.id}: {e}")
            
            if changes:
                sanitized_count += 1
                self.stdout.write(f"  Payment {payment.id}:")
                for change in changes:
                    self.stdout.write(f"    {change}")
                
                if not dry_run:
                    payment.save()
        
        self.stdout.write(f"  Sanitized {sanitized_count} payments")
        self.stdout.write("")

    def sanitize_plans(self, dry_run=False):
        """Sanitize subscription plan data"""
        self.stdout.write("Sanitizing SubscriptionPlan data...")
        
        plans = SubscriptionPlan.objects.all()
        sanitized_count = 0
        
        for plan in plans:
            changes = []
            
            # Sanitize name
            if plan.name:
                try:
                    sanitized_name = InputSanitizer.sanitize_text(plan.name)
                    if sanitized_name != plan.name:
                        changes.append(f"Name: {plan.name} -> {sanitized_name}")
                        if not dry_run:
                            plan.name = sanitized_name
                except Exception as e:
                    self.stdout.write(f"  Error sanitizing name for plan {plan.id}: {e}")
            
            # Sanitize description
            if plan.description:
                try:
                    sanitized_description = InputSanitizer.sanitize_text(plan.description)
                    if sanitized_description != plan.description:
                        changes.append(f"Description: {plan.description} -> {sanitized_description}")
                        if not dry_run:
                            plan.description = sanitized_description
                except Exception as e:
                    self.stdout.write(f"  Error sanitizing description for plan {plan.id}: {e}")
            
            if changes:
                sanitized_count += 1
                self.stdout.write(f"  Plan {plan.id}:")
                for change in changes:
                    self.stdout.write(f"    {change}")
                
                if not dry_run:
                    plan.save()
        
        self.stdout.write(f"  Sanitized {sanitized_count} plans")
        self.stdout.write("")
