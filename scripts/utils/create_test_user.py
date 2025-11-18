#!/usr/bin/env python3
"""
Create a test user and attach a subscription plan.
"""

import os
import sys
from argparse import ArgumentParser
from datetime import timedelta
from pathlib import Path

from django.utils import timezone

DEFAULT_SETTINGS = os.getenv("DJANGO_SETTINGS_MODULE", "config.settings.development")
PROJECT_ROOT = Path(__file__).resolve().parents[2]
SERVER_DIR = PROJECT_ROOT / "server"
if SERVER_DIR.exists():
    sys.path.append(str(SERVER_DIR))

os.environ.setdefault("DJANGO_SETTINGS_MODULE", DEFAULT_SETTINGS)

import django  # noqa: E402

django.setup()

from accounts.models import CustomUser, SubscriptionPlan, Subscription  # noqa: E402


def parse_args():
    parser = ArgumentParser(description="Create a test user and subscription")
    parser.add_argument("--email", default="test@example.com", help="Test user email")
    parser.add_argument("--password", default="testpass123", help="Test user password")
    parser.add_argument("--plan-name", default="Free", help="Subscription plan name")
    return parser.parse_args()


def create_user(email: str, password: str):
    user, created = CustomUser.objects.get_or_create(
        email=email,
        defaults={"first_name": "Test", "last_name": "User", "is_active": True},
    )
    if created:
        user.set_password(password)
        user.save()
        print("✅ Test user created")
    else:
        print("✅ Test user already exists")
    return user


def create_plan(plan_name: str):
    plan, created = SubscriptionPlan.objects.get_or_create(
        name=plan_name,
        defaults={
            "description": f"{plan_name} plan",
            "price_monthly": 0.00,
            "price_yearly": 0.00,
            "max_booths": 3,
            "max_items": 10,
            "is_active": True,
        },
    )
    if created:
        print(f"✅ {plan_name} plan created")
    else:
        print(f"✅ {plan_name} plan already exists")
    return plan


def attach_subscription(user: CustomUser, plan: SubscriptionPlan):
    subscription, created = Subscription.objects.get_or_create(
        user=user,
        defaults={
            "plan": plan,
            "status": "active",
            "start_date": timezone.now(),
            "end_date": timezone.now() + timedelta(days=365),
        },
    )
    if created:
        print("✅ Test subscription created")
    else:
        print("✅ Test subscription already exists")


def main():
    args = parse_args()
    print("Creating test user and subscription...")
    user = create_user(args.email, args.password)
    plan = create_plan(args.plan_name)
    attach_subscription(user, plan)

    print(f"User: {user.email}")
    print(f"Can create booth: {user.can_create_booth()}")
    print(f"Can create item: {user.can_create_item()}")
    print("✅ Test user setup complete!")


if __name__ == "__main__":
    main()
