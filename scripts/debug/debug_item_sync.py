#!/usr/bin/env python3
"""
Debug script to test item sync functionality via Django ORM and API calls.
"""

import os
import sys
from argparse import ArgumentParser
from pathlib import Path

import requests

DEFAULT_SETTINGS = os.getenv("DJANGO_SETTINGS_MODULE", "config.settings.development")
PROJECT_ROOT = Path(__file__).resolve().parents[2]
SERVER_DIR = PROJECT_ROOT / "server"
if SERVER_DIR.exists():
    sys.path.append(str(SERVER_DIR))

os.environ.setdefault("DJANGO_SETTINGS_MODULE", DEFAULT_SETTINGS)

import django  # noqa: E402

django.setup()

from django.contrib.auth import get_user_model  # noqa: E402
from exposcholar.models import Booth, Item  # noqa: E402
from exposcholar.serializers import ItemSerializer  # noqa: E402


User = get_user_model()


def parse_args():
    parser = ArgumentParser(description="Debug item synchronization")
    parser.add_argument(
        "--email",
        default=os.getenv("EXPOSCHOLAR_DEBUG_EMAIL", "admin@example.com"),
        help="User email used for Django lookups and API auth",
    )
    parser.add_argument(
        "--password",
        default=os.getenv("EXPOSCHOLAR_DEBUG_PASSWORD", ""),
        help="API password (if omitted, API tests are skipped)",
    )
    parser.add_argument(
        "--base-url",
        default=os.getenv("EXPOSCHOLAR_API_BASE", "http://127.0.0.1:8000/api/v1"),
        help="API base URL",
    )
    return parser.parse_args()


def authenticate(email: str, password: str, base_url: str) -> str | None:
    if not password:
        print("⚠️  No password provided; skipping API authentication.")
        return None
    auth_url = f"{base_url}/token/"
    try:
        response = requests.post(auth_url, json={"email": email, "password": password}, timeout=10)
        response.raise_for_status()
        token = response.json().get("access")
        if token:
            print("✓ Authentication successful")
        return token
    except Exception as exc:
        print(f"✗ Authentication failed: {exc}")
        return None


def test_item_sync(email: str, password: str, base_url: str):
    print("=== Testing Item Sync Functionality ===\n")

    try:
        user = User.objects.get(email=email)
        print(f"✓ Found test user: {user.email}")
    except User.DoesNotExist:
        print(f"✗ Test user not found: {email}")
        return

    booths = Booth.objects.filter(user=user)
    print(f"✓ Found {booths.count()} booths for user")
    if not booths.exists():
        print("✗ No booths found! Create a booth first.")
        return

    booth = booths.first()
    print(f"✓ Using booth: {booth.title or f'Booth {booth.id}'}")

    existing_items = Item.objects.filter(booth=booth)
    print(f"✓ Found {existing_items.count()} existing items in booth")

    token = authenticate(email, password, base_url)
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"

    test_item_data = {
        "title": "Test Item from Debug Script",
        "description": "This is a test item created by the debug script",
        "notes": "Debug test item",
        "unit_price": 25.50,
        "length": 10.0,
        "width": 5.0,
        "height": 3.0,
        "weight": 1.5,
        "min_order_quantity": 1,
    }

    if token:
        item_url = f"{base_url}/booths/{booth.id}/items/"
        try:
            resp = requests.post(item_url, json=test_item_data, headers=headers, timeout=10)
            print(f"Item creation response status: {resp.status_code}")
            resp.raise_for_status()
            payload = resp.json()
            print("✓ Item created successfully!")
            print(f"Created item ID: {payload.get('id')}")
            created_item = Item.objects.get(id=payload["id"])
            print(f"✓ Item verified in database: {created_item.title}")
        except Exception as exc:
            print(f"✗ Item creation error: {exc}")

        list_url = f"{base_url}/booths/{booth.id}/items/list/"
        try:
            resp = requests.get(list_url, headers=headers, timeout=10)
            print(f"Item list response status: {resp.status_code}")
            resp.raise_for_status()
            items_data = resp.json()
            print(f"✓ Found {len(items_data)} items in booth")
            for item in items_data:
                print(f"  - Item {item['id']}: {item['title']}")
        except Exception as exc:
            print(f"✗ Item list error: {exc}")

    print("\n=== Testing Item Serializer ===")
    serializer = ItemSerializer(data=test_item_data)
    if serializer.is_valid():
        print("✓ Item serializer validation passed")
        print(f"Validated data: {serializer.validated_data}")
    else:
        print("✗ Item serializer validation failed")
        print(f"Errors: {serializer.errors}")


if __name__ == "__main__":
    args = parse_args()
    test_item_sync(args.email, args.password, args.base_url)
