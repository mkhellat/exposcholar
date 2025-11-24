#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Process Subscription Renewals Django management command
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
Management command to process subscription renewals
"""
import logging
from django.core.management.base import BaseCommand
from django.utils import timezone
from django.db import transaction
from datetime import timedelta
from apps.accounts.models import Subscription, SubscriptionPayment, SubscriptionPlan
from apps.accounts.payment_services import get_payment_service

logger = logging.getLogger(__name__)


class Command(BaseCommand):
    help = "Process subscription renewals for active subscriptions"

    def add_arguments(self, parser):
        parser.add_argument(
            '--dry-run',
            action='store_true',
            help='Show what would be done without making changes',
        )
        parser.add_argument(
            '--days-ahead',
            type=int,
            default=7,
            help='Number of days ahead to check for renewals (default: 7)',
        )
        parser.add_argument(
            '--payment-method',
            type=str,
            choices=['stripe', 'paypal', 'wire_transfer'],
            help='Process renewals for specific payment method only',
        )

    def handle(self, *args, **options):
        dry_run = options['dry_run']
        days_ahead = options['days_ahead']
        payment_method = options['payment_method']

        self.stdout.write(
            self.style.SUCCESS(
                f"Processing subscription renewals (days ahead: {days_ahead})"
            )
        )

        if dry_run:
            self.stdout.write(
                self.style.WARNING("DRY RUN MODE - No changes will be made")
            )

        # Find subscriptions that need renewal
        renewal_date = timezone.now() + timedelta(days=days_ahead)
        
        subscriptions_to_renew = Subscription.objects.filter(
            status='active',
            end_date__lte=renewal_date,
            auto_renew=True
        )

        if payment_method:
            # Filter by payment method if specified
            subscriptions_to_renew = subscriptions_to_renew.filter(
                payments__payment_method=payment_method
            ).distinct()

        self.stdout.write(f"Found {subscriptions_to_renew.count()} subscriptions to renew")

        # Process each subscription
        renewed_count = 0
        failed_count = 0

        for subscription in subscriptions_to_renew:
            try:
                result = self.process_subscription_renewal(subscription, dry_run)
                if result['success']:
                    renewed_count += 1
                    self.stdout.write(
                        self.style.SUCCESS(
                            f"Renewed subscription for {subscription.user.email}"
                        )
                    )
                else:
                    failed_count += 1
                    self.stdout.write(
                        self.style.ERROR(
                            f"Failed to renew subscription for {subscription.user.email}: {result['error']}"
                        )
                    )
            except Exception as e:
                failed_count += 1
                logger.error(f"Error processing renewal for {subscription.user.email}: {str(e)}")
                self.stdout.write(
                    self.style.ERROR(
                        f"Error processing renewal for {subscription.user.email}: {str(e)}"
                    )
                )

        # Summary
        self.stdout.write(
            self.style.SUCCESS(
                f"Renewal processing completed: {renewed_count} renewed, {failed_count} failed"
            )
        )

    def process_subscription_renewal(self, subscription, dry_run=False):
        """Process renewal for a single subscription"""
        try:
            # Get the most recent successful payment
            last_payment = SubscriptionPayment.objects.filter(
                subscription=subscription,
                status='completed'
            ).order_by('-payment_date').first()

            if not last_payment:
                return {
                    'success': False,
                    'error': 'No previous successful payment found'
                }

            # Calculate renewal amount
            if subscription.payment_frequency == 'monthly':
                amount = subscription.plan.price_monthly
                new_end_date = subscription.end_date + timedelta(days=30)
            else:
                amount = subscription.plan.price_yearly
                new_end_date = subscription.end_date + timedelta(days=365)

            if dry_run:
                return {
                    'success': True,
                    'message': f'Would renew for ${amount} until {new_end_date}'
                }

            # Process renewal based on payment method
            with transaction.atomic():
                if last_payment.payment_method == 'stripe':
                    return self.process_stripe_renewal(subscription, amount, new_end_date)
                elif last_payment.payment_method == 'paypal':
                    return self.process_paypal_renewal(subscription, amount, new_end_date)
                elif last_payment.payment_method == 'wire_transfer':
                    return self.process_wire_transfer_renewal(subscription, amount, new_end_date)
                else:
                    return {
                        'success': False,
                        'error': f'Unknown payment method: {last_payment.payment_method}'
                    }

        except Exception as e:
            return {
                'success': False,
                'error': str(e)
            }

    def process_stripe_renewal(self, subscription, amount, new_end_date):
        """Process Stripe subscription renewal"""
        try:
            # Get Stripe payment service
            payment_service = get_payment_service('stripe')
            
            # Create new payment intent for renewal
            result = payment_service.create_payment_intent(
                subscription, amount, subscription.payment_frequency
            )
            
            if result['success']:
                # Create renewal payment record
                renewal_payment = SubscriptionPayment.objects.create(
                    subscription=subscription,
                    amount=amount,
                    payment_method='stripe',
                    payment_intent_id=result['payment_intent_id'],
                    status='pending',
                    admin_notes=f'Automatic renewal payment'
                )
                
                # For automatic renewals, we'll mark as completed
                # In production, you might want to wait for webhook confirmation
                renewal_payment.complete_payment(transaction_id=result['payment_intent_id'])
                
                # Extend subscription
                subscription.end_date = new_end_date
                subscription.save()
                
                return {
                    'success': True,
                    'payment_id': renewal_payment.id
                }
            else:
                return {
                    'success': False,
                    'error': result['error']
                }
                
        except Exception as e:
            return {
                'success': False,
                'error': str(e)
            }

    def process_paypal_renewal(self, subscription, amount, new_end_date):
        """Process PayPal subscription renewal"""
        try:
            # Get PayPal payment service
            payment_service = get_payment_service('paypal')
            
            # Create new payment for renewal
            result = payment_service.create_payment(
                subscription, amount, subscription.payment_frequency
            )
            
            if result['success']:
                # Create renewal payment record
                renewal_payment = SubscriptionPayment.objects.create(
                    subscription=subscription,
                    amount=amount,
                    payment_method='paypal',
                    paypal_payment_id=result['payment_id'],
                    status='pending',
                    admin_notes=f'Automatic renewal payment'
                )
                
                # For automatic renewals, we'll mark as completed
                # In production, you might want to wait for webhook confirmation
                renewal_payment.complete_payment(transaction_id=result['payment_id'])
                
                # Extend subscription
                subscription.end_date = new_end_date
                subscription.save()
                
                return {
                    'success': True,
                    'payment_id': renewal_payment.id
                }
            else:
                return {
                    'success': False,
                    'error': result['error']
                }
                
        except Exception as e:
            return {
                'success': False,
                'error': str(e)
            }

    def process_wire_transfer_renewal(self, subscription, amount, new_end_date):
        """Process wire transfer subscription renewal"""
        try:
            # For wire transfers, we create a pending payment
            # and send notification to admin for manual processing
            
            renewal_payment = SubscriptionPayment.objects.create(
                subscription=subscription,
                amount=amount,
                payment_method='wire_transfer',
                status='pending',
                admin_notes=f'Automatic renewal - manual wire transfer required'
            )
            
            # Send notification to admin (implement based on your notification system)
            self.send_renewal_notification(subscription, renewal_payment)
            
            return {
                'success': True,
                'payment_id': renewal_payment.id,
                'message': 'Wire transfer renewal payment created, awaiting manual processing'
            }
            
        except Exception as e:
            return {
                'success': False,
                'error': str(e)
            }

    def send_renewal_notification(self, subscription, payment):
        """Send notification about wire transfer renewal"""
        # Implement notification logic here
        # This could be email, Slack, or other notification methods
        
        logger.info(
            f"Wire transfer renewal required for {subscription.user.email}: "
            f"Payment ID {payment.id}, Amount ${payment.amount}"
        )
        
        # Example: Send email to admin
        # from django.core.mail import send_mail
        # send_mail(
        #     'Wire Transfer Renewal Required',
        #     f'Subscription renewal for {subscription.user.email} requires manual wire transfer processing.',
        #     'noreply@exposcholar.com',
        #     ['admin@exposcholar.com'],
        #     fail_silently=False,
        # )
