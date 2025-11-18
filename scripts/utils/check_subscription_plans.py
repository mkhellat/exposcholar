#!/usr/bin/env python3
"""
Check subscription plans and user entitlements.
"""

import os
import sys
from argparse import ArgumentParser
from pathlib import Path

DEFAULT_SETTINGS = os.getenv("DJANGO_SETTINGS_MODULE", "config.settings.development")
PROJECT_ROOT = Path(__file__).resolve().parents[2]
SERVER_DIR = PROJECT_ROOT / "server"
if SERVER_DIR.exists():
    sys.path.append(str(SERVER_DIR))

os.environ.setdefault("DJANGO_SETTINGS_MODULE", DEFAULT_SETTINGS)

import django  # noqa: E402

django.setup()

from accounts.models import SubscriptionPlan, CustomUser  # noqa: E402


def parse_args():
    parser = ArgumentParser(description="Inspect subscription plans and user entitlements")
    parser.add_argument(
        "--email",
        default=os.getenv("EXPOSCHOLAR_DEBUG_EMAIL", "admin@example.com"),
        help="User email to inspect",
    )
    parser.add_argument(
        "--create-default-plan",
        action="store_true",
        help="Create a default plan if none exist",
    )
    return parser.parse_args()


def check_subscription_plans(user_email: str, create_default_plan: bool):
    print("=== Checking Subscription Plans ===\n")

    plans = SubscriptionPlan.objects.all()
    print(f"Found {plans.count()} subscription plans:")

    for plan in plans:
        print(f"- {plan.name}: max_booths={plan.max_booths}, max_items={plan.max_items}")

    if plans.count() == 0 and create_default_plan:
        print("No subscription plans found. Creating default Free plan...")
        free_plan = SubscriptionPlan.objects.create(
            name="Free",
            description="Default plan",
            price_monthly=0.00,
            price_yearly=0.00,
            max_booths=5,
            max_items=50,
            is_active=True,
        )
        print(f"✓ Created Free plan: max_booths={free_plan.max_booths}, max_items={free_plan.max_items}")

    print("\n=== Checking User Subscription Status ===")
    try:
        user = CustomUser.objects.get(email=user_email)
        print(f"User: {user.email}")

        subscription = getattr(user, "subscription", None)
        if subscription:
            print(f"Subscription: {subscription.plan.name} (Status: {subscription.status})")
        else:
            print("User has no subscription (free tier)")

        print(f"Can create booth: {user.can_create_booth()}")
        print(f"Can create item: {user.can_create_item()}")

    except CustomUser.DoesNotExist:
        print(f"User not found: {user_email}")


if __name__ == "__main__":
    opts = parse_args()
    check_subscription_plans(opts.email, opts.create_default_plan)
