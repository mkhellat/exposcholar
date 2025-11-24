#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Send Email Test Django management command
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
Management command to test email sending functionality
"""
from django.core.management.base import BaseCommand  # pyright: ignore[reportMissingImports]
from django.contrib.auth import get_user_model
from apps.accounts.models import Subscription, SubscriptionPayment, SubscriptionPlan
from apps.accounts.email_automation import EmailAutomation
from decimal import Decimal

User = get_user_model()


class Command(BaseCommand):
    help = 'Test email sending functionality'

    def add_arguments(self, parser):
        parser.add_argument(
            '--email-type',
            type=str,
            choices=[
                'payment_confirmation', 'payment_failure', 'subscription_activation',
                'subscription_cancellation', 'renewal_reminder', 'admin_payment_alert',
                'fraud_alert', 'system_alert', 'welcome'
            ],
            help='Type of email to send',
        )
        parser.add_argument(
            '--user-email',
            type=str,
            help='User email address (will create test user if not exists)',
        )
        parser.add_argument(
            '--all',
            action='store_true',
            help='Send all email types for testing',
        )

    def handle(self, *args, **options):
        # Get or create test user
        user_email = options.get('user_email', 'test@example.com')
        try:
            user = User.objects.get(email=user_email)
        except User.DoesNotExist:
            user = User.objects.create_user(
                username='testuser',
                email=user_email,
                first_name='Test',
                last_name='User',
                password='testpass123'
            )
            self.stdout.write(f"Created test user: {user.email}")

        # Get or create test subscription plan
        try:
            plan = SubscriptionPlan.objects.get(name='Pro')
        except SubscriptionPlan.DoesNotExist:
            plan = SubscriptionPlan.objects.create(
                name='Pro',
                description='Professional plan for testing',
                price=Decimal('29.99'),
                is_active=True
            )
            self.stdout.write(f"Created test plan: {plan.name}")

        # Get or create test subscription
        try:
            subscription = Subscription.objects.get(user=user, plan=plan)
        except Subscription.DoesNotExist:
            subscription = Subscription.objects.create(
                user=user,
                plan=plan,
                status='active',
                payment_frequency='monthly'
            )
            self.stdout.write(f"Created test subscription: {subscription.id}")

        # Get or create test payment
        try:
            payment = SubscriptionPayment.objects.filter(subscription=subscription).first()
        except SubscriptionPayment.DoesNotExist:
            payment = None

        if not payment:
            payment = SubscriptionPayment.objects.create(
                subscription=subscription,
                amount=Decimal('29.99'),
                currency='USD',
                payment_method='stripe',
                status='completed',
                transaction_id='test_txn_123'
            )
            self.stdout.write(f"Created test payment: {payment.id}")

        email_type = options.get('email_type')
        send_all = options.get('all', False)

        if send_all:
            self.send_all_emails(user, subscription, payment)
        elif email_type:
            self.send_specific_email(email_type, user, subscription, payment)
        else:
            self.stdout.write("Please specify --email-type or --all")
            return

        self.stdout.write(self.style.SUCCESS("Email test completed!"))

    def send_all_emails(self, user, subscription, payment):
        """Send all email types for testing"""
        email_types = [
            'payment_confirmation', 'payment_failure', 'subscription_activation',
            'subscription_cancellation', 'renewal_reminder', 'admin_payment_alert',
            'fraud_alert', 'system_alert', 'welcome'
        ]

        for email_type in email_types:
            self.stdout.write(f"Sending {email_type}...")
            success = self.send_specific_email(email_type, user, subscription, payment)
            if success:
                self.stdout.write(self.style.SUCCESS(f"✓ {email_type} sent successfully"))
            else:
                self.stdout.write(self.style.ERROR(f"✗ {email_type} failed to send"))

    def send_specific_email(self, email_type, user, subscription, payment):
        """Send a specific email type"""
        try:
            if email_type == 'payment_confirmation':
                return EmailAutomation.send_payment_confirmation(payment, user)
            
            elif email_type == 'payment_failure':
                return EmailAutomation.send_payment_failure(
                    payment, user, "Test error message"
                )
            
            elif email_type == 'subscription_activation':
                return EmailAutomation.send_subscription_activation(subscription, user)
            
            elif email_type == 'subscription_cancellation':
                return EmailAutomation.send_subscription_cancellation(
                    subscription, user, "Test cancellation reason"
                )
            
            elif email_type == 'renewal_reminder':
                return EmailAutomation.send_renewal_reminder(subscription, user, 7)
            
            elif email_type == 'admin_payment_alert':
                return EmailAutomation.send_admin_payment_alert(
                    payment, user, "Test Payment Alert"
                )
            
            elif email_type == 'fraud_alert':
                risk_analysis = {
                    'risk_score': 85,
                    'risk_level': 'HIGH',
                    'risk_factors': [
                        'Duplicate payment detected',
                        'Suspicious IP address',
                        'Unusual payment amount'
                    ]
                }
                return EmailAutomation.send_fraud_alert(payment, user, risk_analysis)
            
            elif email_type == 'system_alert':
                return EmailAutomation.send_system_alert(
                    "Test System Alert",
                    "This is a test system alert message",
                    "high"
                )
            
            elif email_type == 'welcome':
                return EmailAutomation.send_welcome_email(user)
            
            else:
                self.stdout.write(self.style.ERROR(f"Unknown email type: {email_type}"))
                return False
                
        except Exception as e:
            self.stdout.write(self.style.ERROR(f"Error sending {email_type}: {e}"))
            return False
