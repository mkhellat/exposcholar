#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Expired Subscriptions Django management command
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

from django.core.management.base import BaseCommand
from django.utils import timezone
from django.db import transaction

from apps.accounts.models import Subscription, SubscriptionPlan


class Command(BaseCommand):
    help = "Mark expired subscriptions and downgrade users to Free plan"

    def add_arguments(self, parser):
        parser.add_argument(
            '--dry-run',
            action='store_true',
            help='Show what would be done without making changes',
        )

    def handle(self, *args, **options):
        dry_run = options['dry_run']
        now = timezone.now()
        
        # Find subscriptions that have expired
        expired_subscriptions = Subscription.objects.filter(
            status='active',
            end_date__lt=now
        )
        
        if not expired_subscriptions.exists():
            self.stdout.write(
                self.style.SUCCESS("No expired subscriptions found.")
            )
            return
        
        # Get the Free plan
        try:
            free_plan = SubscriptionPlan.objects.get(name="Free")
        except SubscriptionPlan.DoesNotExist:
            self.stdout.write(
                self.style.ERROR("Free plan not found. Please run setup_subscription_plans first.")
            )
            return
        
        self.stdout.write(f"Found {expired_subscriptions.count()} expired subscriptions:")
        
        for subscription in expired_subscriptions:
            user = subscription.user
            days_expired = (now - subscription.end_date).days
            
            self.stdout.write(
                f"  - User: {user.email} (Plan: {subscription.plan.name}, "
                f"Expired {days_expired} days ago)"
            )
            
            if not dry_run:
                with transaction.atomic():
                    # Mark subscription as expired
                    subscription.status = 'expired'
                    subscription.save()
                    
                    # Create new Free plan subscription
                    new_subscription = Subscription.objects.create(
                        user=user,
                        plan=free_plan,
                        status='active',
                        payment_frequency='yearly',
                        start_date=now,
                        end_date=now + timezone.timedelta(days=365),
                        auto_renew=False
                    )
                    
                    self.stdout.write(
                        self.style.SUCCESS(
                            f"    ✓ Downgraded {user.email} to Free plan"
                        )
                    )
            else:
                self.stdout.write(
                    self.style.WARNING(
                        f"    [DRY RUN] Would downgrade {user.email} to Free plan"
                    )
                )
        
        if dry_run:
            self.stdout.write(
                self.style.WARNING(
                    "\nThis was a dry run. Use --dry-run=False to apply changes."
                )
            )
        else:
            self.stdout.write(
                self.style.SUCCESS(
                    f"\nSuccessfully processed {expired_subscriptions.count()} expired subscriptions."
                )
            )
