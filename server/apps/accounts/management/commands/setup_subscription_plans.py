#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Setup Subscription Plans Django management command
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

from apps.accounts.models import SubscriptionPlan


class Command(BaseCommand):
    help = "Creates the default subscription plans for the application"

    def handle(self, *args, **options):
        self.stdout.write("Creating subscription plans...")

        # Define the plans
        plans = [
            {
                "name": "Free",
                "description": "Free plan with limited booth and item uploads",
                "price_monthly": 0.00,
                "price_yearly": 0.00,
                "max_booths": 5,
                "max_items": 100,
                "is_active": True,
            },
            {
                "name": "Plus",
                "description": "Ideal for regular exhibitors with more booth and item uploads",
                "price_monthly": 20.00,
                "price_yearly": 200.00,  # 10 months for yearly payment = $200
                "max_booths": 100,
                "max_items": 10000,
                "is_active": True,
            },
            {
                "name": "Pro",
                "description": "Perfect for professional exhibitors with maximum booth and item uploads",
                "price_monthly": 100.00,
                "price_yearly": 1000.00,  # 10 months for yearly payment = $1000
                "max_booths": 1000,
                "max_items": 100000,
                "is_active": True,
            },
            {
                "name": "Unlimited",
                "description": "Unlimited booths and items for enterprise users",
                "price_monthly": 500.00,
                "price_yearly": 5000.00,  # 10 months for yearly payment = $5000
                "max_booths": 999999999,  # Very large number indicates unlimited
                "max_items": 999999999,  # Very large number indicates unlimited
                "is_active": True,
            },
        ]

        # Create or update the plans
        for plan_data in plans:
            plan, created = SubscriptionPlan.objects.update_or_create(
                name=plan_data["name"], defaults=plan_data
            )

            action = "Created" if created else "Updated"
            self.stdout.write(self.style.SUCCESS(f"{action} {plan.name} plan"))

        self.stdout.write(self.style.SUCCESS("Subscription plans setup complete!"))
