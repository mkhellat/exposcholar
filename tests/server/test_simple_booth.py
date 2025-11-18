#!/usr/bin/env python3
"""
Simple test to create a booth and identify the AssertionError
"""

import os
import sys
import django

# Setup Django
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'django_project.settings')
django.setup()

from django.contrib.auth import get_user_model
from exposcholar.models import Booth

User = get_user_model()

def test_simple_booth_creation():
    print("=== Testing Simple Booth Creation ===")
    
    # Get the test user
    try:
        user = User.objects.get(email='mhmdmasoumi@gmail.com')
        print(f"✅ Found user: {user.email}")
    except User.DoesNotExist:
        print("❌ User not found")
        return
    
    # Test can_create_booth method
    try:
        can_create = user.can_create_booth()
        print(f"✅ can_create_booth(): {can_create}")
    except Exception as e:
        print(f"❌ Error in can_create_booth(): {e}")
        import traceback
        traceback.print_exc()
        return
    
    # Test simple booth creation
    try:
        booth = Booth.objects.create(
            user=user,
            title="Test Booth Simple",
            notes="Test notes",
            website="https://www.test.com",
            address="123 Test St",
            city="Test City",
            phone="123-456-7890",
            postal_code="12345",
            state="Test State",
            booth_number="A1",
            event_name="Test Event",
            hall="Test Hall"
        )
        print(f"✅ Booth created successfully: {booth.id}")
        print(f"✅ Booth title: {booth.title}")
        
        # Clean up
        booth.delete()
        print("✅ Booth deleted")
        
    except Exception as e:
        print(f"❌ Error creating booth: {e}")
        import traceback
        traceback.print_exc()

if __name__ == "__main__":
    test_simple_booth_creation()
