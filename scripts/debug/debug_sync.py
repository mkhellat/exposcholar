#!/usr/bin/env python3
"""
Debug script to test the sync process by exercising booth/item APIs.
"""

import os
from argparse import ArgumentParser

import requests


def parse_args():
    parser = ArgumentParser(description="ExpoScholar sync debugging helper")
    parser.add_argument(
        "--base-url",
        default=os.getenv("EXPOSCHOLAR_API_BASE", "http://127.0.0.1:8000/api/v1"),
        help="API base URL",
    )
    parser.add_argument(
        "--email",
        default=os.getenv("EXPOSCHOLAR_DEBUG_EMAIL", "admin@example.com"),
        help="User email used for JWT authentication",
    )
    parser.add_argument(
        "--password",
        default=os.getenv("EXPOSCHOLAR_DEBUG_PASSWORD", ""),
        help="User password used for JWT authentication",
    )
    return parser.parse_args()


def get_auth_token(base_url: str, email: str, password: str) -> str | None:
    """Get authentication token"""
    if not password:
        print("⚠️  No password provided; skipping authenticated tests.")
        return None
    try:
        response = requests.post(
            f"{base_url}/token/",
            json={"email": email, "password": password},
            timeout=10,
        )
        response.raise_for_status()
        token = response.json().get("access")
        if token:
            print("✓ Authentication successful")
        return token
    except Exception as exc:
        print(f"Failed to get auth token: {exc}")
        return None


def test_item_creation(base_url: str, email: str, password: str):
    """Test item creation for each booth"""
    token = get_auth_token(base_url, email, password)
    if not token:
        return

    headers = {"Authorization": f"Bearer {token}"}

    response = requests.get(f"{base_url}/booths/list/", headers=headers, timeout=10)
    if response.status_code != 200:
        print(f"Failed to get booths: {response.status_code} - {response.text}")
        return

    booths = response.json()
    print(f"Found {len(booths)} booths")

    for booth in booths:
        booth_id = booth["id"]
        print(f"\nTesting item creation for booth {booth_id} ({booth['title']})")

        item_data = {
            "title": f"Debug Item for Booth {booth_id}",
            "description": "Created by debug script",
            "unit_price": 25.99,
            "length": 10.5,
            "width": 8.0,
            "height": 5.0,
            "weight": 2.5,
            "min_order_quantity": 1,
        }

        response = requests.post(
            f"{base_url}/booths/{booth_id}/items/",
            json=item_data,
            headers=headers,
            timeout=10,
        )

        if response.status_code == 201:
            item = response.json()
            print(f"✅ Successfully created item {item['id']}: {item['title']}")
        else:
            print(f"❌ Failed to create item: {response.status_code} - {response.text}")

    print("\nChecking existing items...")
    for booth in booths:
        booth_id = booth["id"]
        response = requests.get(
            f"{base_url}/booths/{booth_id}/items/list/",
            headers=headers,
            timeout=10,
        )
        if response.status_code == 200:
            items = response.json()
            print(f"Booth {booth_id} has {len(items)} items")
            for item in items:
                print(f"  - Item {item['id']}: {item['title']} (${item['unit_price']})")
        else:
            print(f"Failed to get items for booth {booth_id}: {response.status_code}")


if __name__ == "__main__":
    opts = parse_args()
    test_item_creation(opts.base_url, opts.email, opts.password)
