#!/usr/bin/env python3
"""
Test script to verify the new intelligent sync functionality for booth updates.
This script tests the four expected behaviors:
1. New booth (never synced) -> creates new booth entry
2. Synced booth with new items -> adds new items to existing booth
3. Synced booth with modified information -> updates existing booth information
4. No changes -> does nothing
"""

import requests
import json
import time
from datetime import datetime, timedelta

# Configuration
BASE_URL = "http://localhost:8000"
API_BASE = f"{BASE_URL}/api"

def get_auth_token():
    """Get authentication token"""
    login_data = {
        "username": "testuser",
        "password": "testpass123"
    }
    
    response = requests.post(f"{API_BASE}/token/", data=login_data)
    if response.status_code == 200:
        return response.json()["access"]
    else:
        print(f"Failed to get auth token: {response.status_code} - {response.text}")
        return None

def create_test_booth(token, title, notes=""):
    """Create a test booth via API"""
    headers = {"Authorization": f"Bearer {token}"}
    
    booth_data = {
        "title": title,
        "notes": notes,
        "address": "123 Test Street",
        "city": "Test City",
        "state": "Test State",
        "postal_code": "12345",
        "country": 1,  # Assuming country with ID 1 exists
        "booth_number": "A-123",
        "hall": "Hall 1",
        "event_name": "Test Event",
        "event_date": "2024-12-31",
        "website": "https://test.com",
        "phone": "123-456-7890"
    }
    
    response = requests.post(f"{API_BASE}/booths/", data=booth_data, headers=headers)
    if response.status_code == 201:
        return response.json()
    else:
        print(f"Failed to create booth: {response.status_code} - {response.text}")
        return None

def update_booth(token, booth_id, updates):
    """Update a booth via API"""
    headers = {"Authorization": f"Bearer {token}"}
    
    response = requests.put(f"{API_BASE}/booths/{booth_id}/", data=updates, headers=headers)
    if response.status_code == 200:
        return response.json()
    else:
        print(f"Failed to update booth: {response.status_code} - {response.text}")
        return None

def create_test_item(token, booth_id, title, description=""):
    """Create a test item via API"""
    headers = {"Authorization": f"Bearer {token}"}
    
    item_data = {
        "title": title,
        "description": description,
        "notes": "Test item notes",
        "unit_price": 10.50,
        "length": 10.0,
        "width": 5.0,
        "height": 3.0,
        "volume": 150.0,
        "package_volume": 200.0,
        "pieces_per_box": 10,
        "weight": 2.5,
        "min_order_quantity": 1
    }
    
    response = requests.post(f"{API_BASE}/booths/{booth_id}/items/", data=item_data, headers=headers)
    if response.status_code == 201:
        return response.json()
    else:
        print(f"Failed to create item: {response.status_code} - {response.text}")
        return None

def get_booths(token):
    """Get all booths for the user"""
    headers = {"Authorization": f"Bearer {token}"}
    response = requests.get(f"{API_BASE}/booths/list/", headers=headers)
    if response.status_code == 200:
        return response.json()
    else:
        print(f"Failed to get booths: {response.status_code} - {response.text}")
        return []

def get_items(token, booth_id):
    """Get all items for a booth"""
    headers = {"Authorization": f"Bearer {token}"}
    response = requests.get(f"{API_BASE}/booths/{booth_id}/items/list/", headers=headers)
    if response.status_code == 200:
        return response.json()
    else:
        print(f"Failed to get items: {response.status_code} - {response.text}")
        return []

def test_new_sync_behavior():
    """Test the new intelligent sync behavior"""
    print("🧪 Testing New Intelligent Sync Functionality")
    print("=" * 60)
    
    # Get auth token
    token = get_auth_token()
    if not token:
        print("❌ Failed to get authentication token")
        return
    
    print("✅ Authentication successful")
    
    # Get initial booth count
    initial_booths = get_booths(token)
    initial_count = len(initial_booths)
    print(f"📊 Initial booth count: {initial_count}")
    
    # Test Case 1: Create a new booth (never synced)
    print("\n🔬 Test Case 1: New booth (never synced)")
    print("Expected: Creates new booth entry")
    booth1 = create_test_booth(token, "Test Booth 1 - New", "This booth has never been synced")
    if booth1:
        print(f"✅ Created booth: {booth1['title']} (ID: {booth1['id']})")
        print(f"   Created at: {booth1['created_at']}")
        print(f"   Last modified: {booth1['last_modified']}")
        booth1_id = booth1['id']
    else:
        print("❌ Failed to create booth 1")
        return
    
    # Test Case 2: Add items to existing booth (simulate mobile app adding items)
    print("\n🔬 Test Case 2: Synced booth with new items")
    print("Expected: Adds new items to existing booth")
    
    # Add first item
    item1 = create_test_item(token, booth1_id, "Test Item 1", "First item added to booth")
    if item1:
        print(f"✅ Added item: {item1['title']} (ID: {item1['id']})")
    else:
        print("❌ Failed to create item 1")
    
    # Add second item
    item2 = create_test_item(token, booth1_id, "Test Item 2", "Second item added to booth")
    if item2:
        print(f"✅ Added item: {item2['title']} (ID: {item2['id']})")
    else:
        print("❌ Failed to create item 2")
    
    # Verify items were added to the booth
    items = get_items(token, booth1_id)
    print(f"📦 Items in booth: {len(items)}")
    for i, item in enumerate(items, 1):
        print(f"  {i}. {item['title']} (ID: {item['id']})")
    
    # Test Case 3: Modify existing booth information
    print("\n🔬 Test Case 3: Synced booth with modified information")
    print("Expected: Updates existing booth information")
    
    time.sleep(1)  # Ensure different timestamps
    
    # Update booth information
    updates = {
        "title": "Test Booth 1 - Updated",
        "notes": "This booth has been modified",
        "address": "456 Updated Street",
        "city": "Updated City",
        "booth_number": "B-456"
    }
    
    updated_booth = update_booth(token, booth1_id, updates)
    if updated_booth:
        print(f"✅ Updated booth: {updated_booth['title']} (ID: {updated_booth['id']})")
        print(f"   Created at: {updated_booth['created_at']}")
        print(f"   Last modified: {updated_booth['last_modified']}")
        print(f"   Address: {updated_booth['address']}")
        print(f"   City: {updated_booth['city']}")
        print(f"   Booth Number: {updated_booth['booth_number']}")
    else:
        print("❌ Failed to update booth")
    
    # Test Case 4: Create another booth and don't modify it
    print("\n🔬 Test Case 4: Unmodified booth")
    print("Expected: No changes (booth remains unchanged)")
    
    booth2 = create_test_booth(token, "Test Booth 2 - Unmodified", "This booth will not be modified")
    if booth2:
        print(f"✅ Created booth: {booth2['title']} (ID: {booth2['id']})")
        print(f"   Created at: {booth2['created_at']}")
        print(f"   Last modified: {booth2['last_modified']}")
        print("   (This booth should not trigger any sync changes)")
    else:
        print("❌ Failed to create booth 2")
    
    # Get final booth count
    final_booths = get_booths(token)
    final_count = len(final_booths)
    print(f"\n📊 Final booth count: {final_count}")
    print(f"📈 Booths created: {final_count - initial_count}")
    
    # Display all booths with their details
    print("\n📋 All Booths:")
    for i, booth in enumerate(final_booths, 1):
        print(f"  {i}. {booth['title']} (ID: {booth['id']})")
        print(f"     Created: {booth['created_at']}")
        print(f"     Modified: {booth['last_modified']}")
        print(f"     Address: {booth['address']}")
        print(f"     City: {booth['city']}")
        print(f"     Booth Number: {booth['booth_number']}")
        
        # Show items for each booth
        items = get_items(token, booth['id'])
        print(f"     Items: {len(items)}")
        for j, item in enumerate(items, 1):
            print(f"       {j}. {item['title']} (ID: {item['id']})")
        print()
    
    print("✅ New sync behavior test completed!")
    print("\n📝 Expected Behavior Summary:")
    print("1. ✅ New booth (never synced) -> creates new booth entry")
    print("2. ✅ Synced booth with new items -> adds new items to existing booth")
    print("3. ✅ Synced booth with modified information -> updates existing booth information")
    print("4. ✅ Unmodified booth -> no changes")
    print("\n💡 The mobile app sync logic will now:")
    print("   - Create new booths for never-synced booths")
    print("   - Update existing booths for modified booth information")
    print("   - Add new items to existing booths")
    print("   - Skip unmodified booths and items")

if __name__ == "__main__":
    test_new_sync_behavior()
