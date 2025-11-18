#!/usr/bin/env python3
"""
Debug script to test booth creation and identify the AssertionError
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

from django.contrib.auth import get_user_model  # noqa: E402
from exposcholar.models import Booth  # noqa: E402
from exposcholar.serializers import BoothSerializer  # noqa: E402

def parse_args():
    parser = ArgumentParser(description="Debug booth creation")
    parser.add_argument(
        "--email",
        default=os.getenv("EXPOSCHOLAR_DEBUG_EMAIL", "admin@example.com"),
        help="User email to use for booth creation",
    )
    return parser.parse_args()


User = get_user_model()


def test_booth_creation(user_email: str):
    print("=== Testing Booth Creation ===")
    
    # Get the test user
    try:
        user = User.objects.get(email=user_email)
        print(f"✅ Found user: {user.email}")
    except User.DoesNotExist:
        print(f"❌ User not found: {user_email}")
        return
    
    # Test can_create_booth method
    try:
        can_create = user.can_create_booth()
        print(f"✅ can_create_booth(): {can_create}")
    except Exception as e:
        print(f"❌ Error in can_create_booth(): {e}")
        return
    
    # Test booth data
    booth_data = {
        "title": "Test Booth Debug",
        "notes": "Test notes",
        "website": "https://www.test.com",
        "address": "123 Test St",
        "city": "Test City",
        "phone": "123-456-7890",
        "postal_code": "12345",
        "state": "Test State",
        "booth_number": "A1",
        "event_name": "Test Event",
        "hall": "Test Hall"
    }
    
    # Test serializer
    try:
        serializer = BoothSerializer(data=booth_data)
        print(f"✅ Serializer created")
        
        if serializer.is_valid():
            print("✅ Serializer is valid")
            print(f"✅ Validated data: {serializer.validated_data}")
            
            # Try to save
            try:
                booth = serializer.save(user=user)
                print(f"✅ Booth created successfully: {booth.id}")
                print(f"✅ Booth title: {booth.title}")
            except Exception as e:
                print(f"❌ Error saving booth: {e}")
                import traceback
                traceback.print_exc()
        else:
            print(f"❌ Serializer errors: {serializer.errors}")
    except Exception as e:
        print(f"❌ Error creating serializer: {e}")
        import traceback
        traceback.print_exc()

if __name__ == "__main__":
    args = parse_args()
    test_booth_creation(args.email)
