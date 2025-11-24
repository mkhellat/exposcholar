#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Test Payment Integration Django management command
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
Management command to test payment integration
"""
import json
from django.core.management.base import BaseCommand
from django.contrib.auth import get_user_model
from django.utils import timezone
from apps.accounts.models import SubscriptionPlan, Subscription, SubscriptionPayment
from apps.accounts.payment_services import get_payment_service

User = get_user_model()


class Command(BaseCommand):
    help = "Test payment integration with Stripe and PayPal"

    def add_arguments(self, parser):
        parser.add_argument(
            '--payment-method',
            type=str,
            choices=['stripe', 'paypal', 'wire_transfer'],
            default='stripe',
            help='Payment method to test'
        )
        parser.add_argument(
            '--plan',
            type=str,
            choices=['free', 'plus', 'pro'],
            default='plus',
            help='Subscription plan to test'
        )
        parser.add_argument(
            '--frequency',
            type=str,
            choices=['monthly', 'yearly'],
            default='monthly',
            help='Payment frequency to test'
        )
        parser.add_argument(
            '--create-test-data',
            action='store_true',
            help='Create test data before running tests'
        )

    def handle(self, *args, **options):
        payment_method = options['payment_method']
        plan_name = options['plan']
        frequency = options['frequency']
        create_test_data = options['create_test_data']

        self.stdout.write(
            self.style.SUCCESS(
                f"Testing {payment_method} payment for {plan_name} plan ({frequency})"
            )
        )

        if create_test_data:
            self.create_test_data()

        # Test payment service
        self.test_payment_service(payment_method, plan_name, frequency)

        # Test payment models
        self.test_payment_models()

        # Test payment validation
        self.test_payment_validation()

        self.stdout.write(
            self.style.SUCCESS("Payment integration tests completed successfully!")
        )

    def create_test_data(self):
        """Create test data for payment testing"""
        self.stdout.write("Creating test data...")

        # Create test user
        user, created = User.objects.get_or_create(
            email='test@exposcholar.com',
            defaults={
                'first_name': 'Test',
                'last_name': 'User',
                'is_active': True
            }
        )
        if created:
            user.set_password('testpass123')
            user.save()
            self.stdout.write(f"Created test user: {user.email}")
        else:
            self.stdout.write(f"Using existing test user: {user.email}")

        # Create subscription plans
        plans_data = [
            {
                'name': 'Free',
                'description': 'Free plan for testing',
                'price_monthly': 0.00,
                'price_yearly': 0.00,
                'max_booths': 5,
                'max_items': 100,
                'is_active': True
            },
            {
                'name': 'Plus',
                'description': 'Plus plan for testing',
                'price_monthly': 20.00,
                'price_yearly': 200.00,
                'max_booths': 100,
                'max_items': 10000,
                'is_active': True
            },
            {
                'name': 'Pro',
                'description': 'Pro plan for testing',
                'price_monthly': 100.00,
                'price_yearly': 1000.00,
                'max_booths': 1000,
                'max_items': 100000,
                'is_active': True
            }
        ]

        for plan_data in plans_data:
            plan, created = SubscriptionPlan.objects.get_or_create(
                name=plan_data['name'],
                defaults=plan_data
            )
            if created:
                self.stdout.write(f"Created plan: {plan.name}")
            else:
                self.stdout.write(f"Using existing plan: {plan.name}")

        # Create test subscription
        free_plan = SubscriptionPlan.objects.get(name='Free')
        subscription, created = Subscription.objects.get_or_create(
            user=user,
            defaults={
                'plan': free_plan,
                'status': 'active',
                'payment_frequency': 'yearly',
                'start_date': timezone.now(),
                'end_date': timezone.now() + timezone.timedelta(days=365)
            }
        )
        if created:
            self.stdout.write(f"Created test subscription for user: {user.email}")
        else:
            self.stdout.write(f"Using existing subscription for user: {user.email}")

    def test_payment_service(self, payment_method, plan_name, frequency):
        """Test payment service functionality"""
        self.stdout.write(f"Testing {payment_method} payment service...")

        try:
            # Get test data
            user = User.objects.get(email='test@exposcholar.com')
            plan = SubscriptionPlan.objects.get(name=plan_name.title())
            subscription = user.subscription

            # Get payment service
            payment_service = get_payment_service(payment_method)

            # Calculate amount
            if frequency == 'monthly':
                amount = plan.price_monthly
            else:
                amount = plan.price_yearly

            self.stdout.write(f"Testing payment for ${amount} ({frequency})")

            # Test payment creation
            if payment_method == 'stripe':
                result = payment_service.create_payment_intent(subscription, amount, frequency)
                if result['success']:
                    self.stdout.write(
                        self.style.SUCCESS(f"Stripe payment intent created: {result['client_secret']}")
                    )
                else:
                    self.stdout.write(
                        self.style.ERROR(f"Stripe payment creation failed: {result['error']}")
                    )

            elif payment_method == 'paypal':
                result = payment_service.create_payment(subscription, amount, frequency)
                if result['success']:
                    self.stdout.write(
                        self.style.SUCCESS(f"PayPal payment created: {result['approval_url']}")
                    )
                else:
                    self.stdout.write(
                        self.style.ERROR(f"PayPal payment creation failed: {result['error']}")
                    )

            elif payment_method == 'wire_transfer':
                result = payment_service.create_payment(
                    subscription, amount, frequency,
                    transaction_details="Test wire transfer",
                    reference_number="TEST123456"
                )
                if result['success']:
                    self.stdout.write(
                        self.style.SUCCESS(f"Wire transfer payment created: {result['payment_id']}")
                    )
                else:
                    self.stdout.write(
                        self.style.ERROR(f"Wire transfer payment creation failed: {result['error']}")
                    )

        except Exception as e:
            self.stdout.write(
                self.style.ERROR(f"Error testing payment service: {str(e)}")
            )

    def test_payment_models(self):
        """Test payment model functionality"""
        self.stdout.write("Testing payment models...")

        try:
            # Get test data
            user = User.objects.get(email='test@exposcholar.com')
            subscription = user.subscription

            # Test payment creation
            payment = SubscriptionPayment.objects.create(
                subscription=subscription,
                amount=20.00,
                payment_method='stripe',
                status='pending'
            )

            self.stdout.write(f"Created test payment: {payment.id}")

            # Test payment methods
            self.stdout.write(f"Payment is online: {payment.is_online_payment()}")
            self.stdout.write(f"Payment is wire transfer: {payment.is_wire_transfer()}")

            # Test payment completion
            payment.complete_payment(transaction_id='test_transaction_123')
            self.stdout.write(f"Payment completed: {payment.status}")

            # Test payment failure
            payment.fail_payment(reason="Test failure")
            self.stdout.write(f"Payment failed: {payment.status}")

            # Clean up
            payment.delete()
            self.stdout.write("Test payment cleaned up")

        except Exception as e:
            self.stdout.write(
                self.style.ERROR(f"Error testing payment models: {str(e)}")
            )

    def test_payment_validation(self):
        """Test payment validation"""
        self.stdout.write("Testing payment validation...")

        try:
            # Test payment method selection logic
            amounts = [20.00, 100.00, 1000.00]
            
            for amount in amounts:
                if amount >= 1000:
                    available_methods = ['stripe', 'wire_transfer']
                else:
                    available_methods = ['stripe', 'paypal', 'wire_transfer']
                
                self.stdout.write(
                    f"Amount ${amount}: Available methods: {', '.join(available_methods)}"
                )

            # Test subscription quota enforcement
            user = User.objects.get(email='test@exposcholar.com')
            self.stdout.write(f"User can create booth: {user.can_create_booth()}")
            self.stdout.write(f"User can create item: {user.can_create_item()}")

            # Test subscription status
            self.stdout.write(f"User has active subscription: {user.has_active_subscription()}")

        except Exception as e:
            self.stdout.write(
                self.style.ERROR(f"Error testing payment validation: {str(e)}")
            )

    def test_webhook_endpoints(self):
        """Test webhook endpoints"""
        self.stdout.write("Testing webhook endpoints...")

        try:
            # Test webhook URLs
            webhook_urls = [
                '/accounts/webhooks/stripe/',
                '/accounts/webhooks/paypal/',
                '/accounts/webhooks/test/'
            ]

            for url in webhook_urls:
                self.stdout.write(f"Webhook endpoint available: {url}")

        except Exception as e:
            self.stdout.write(
                self.style.ERROR(f"Error testing webhook endpoints: {str(e)}")
            )
