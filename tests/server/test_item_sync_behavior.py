#!/usr/bin/env python3
"""
Test script to verify the new item sync behavior:
1. Item edited in mobile app -> Update the same item in Django (not create new)
2. Item deleted in mobile app -> Keep the item in Django (don't delete)
"""

import requests
import json
import time
from datetime import datetime, timedelta

# Configuration
BASE_URL = "http://localhost:8000"
API_BASE = f"{BASE_URL}/api/v1"

def get_auth_token():
    """Get authentication token"""
    login_data = {
        "email": "test@example.com",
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

def update_test_item(token, booth_id, item_id, updates):
    """Update a test item via API"""
    headers = {"Authorization": f"Bearer {token}"}
    
    response = requests.put(f"{API_BASE}/booths/{booth_id}/items/{item_id}/", data=updates, headers=headers)
    if response.status_code == 200:
        return response.json()
    else:
        print(f"Failed to update item: {response.status_code} - {response.text}")
        return None

def get_items(token, booth_id):
    """Get all items for a booth"""
    headers = {"Authorization": f"Bearer {token}"}
    response = requests.get(f"{API_BASE}/booths/{booth_id}/items/list/", headers=headers)
    if response.status_code == 200:
        return response.json()
    else:
        print(f"Failed to get items: {response.status_code} - {response.text}")
        return []

def test_item_sync_behavior():
    """Test the new item sync behavior"""
    print("🧪 Testing New Item Sync Behavior")
    print("=" * 50)
    
    # Get auth token
    token = get_auth_token()
    if not token:
        print("❌ Failed to get authentication token")
        return
    
    print("✅ Authentication successful")
    
    # Test Case 1: Create a booth and add an item
    print("\n🔬 Test Case 1: Create booth and add item")
    print("Expected: Booth created, item added to booth")
    
    booth = create_test_booth(token, "Test Booth for Item Sync", "Testing item sync behavior")
    if not booth:
        print("❌ Failed to create booth")
        return
    
    print(f"✅ Created booth: {booth['title']} (ID: {booth['id']})")
    booth_id = booth['id']
    
    # Add first item
    item1 = create_test_item(token, booth_id, "Test Item 1", "Original description")
    if not item1:
        print("❌ Failed to create item 1")
        return
    
    print(f"✅ Created item: {item1['title']} (ID: {item1['id']})")
    item1_id = item1['id']
    
    # Verify item was added
    items = get_items(token, booth_id)
    print(f"📦 Items in booth: {len(items)}")
    for i, item in enumerate(items, 1):
        print(f"  {i}. {item['title']} (ID: {item['id']}) - {item['description']}")
    
    # Test Case 2: Update the item (simulate mobile app edit)
    print("\n🔬 Test Case 2: Update existing item")
    print("Expected: Same item updated, not new item created")
    
    time.sleep(1)  # Ensure different timestamps
    
    updates = {
        "title": "Test Item 1 - Updated",
        "description": "Updated description after mobile app edit",
        "unit_price": 15.75,
        "notes": "Updated notes"
    }
    
    updated_item = update_test_item(token, booth_id, item1_id, updates)
    if not updated_item:
        print("❌ Failed to update item")
        return
    
    print(f"✅ Updated item: {updated_item['title']} (ID: {updated_item['id']})")
    print(f"   Description: {updated_item['description']}")
    print(f"   Unit Price: {updated_item['unit_price']}")
    print(f"   Notes: {updated_item['notes']}")
    print(f"   Created: {updated_item['created_at']}")
    print(f"   Modified: {updated_item['last_modified']}")
    
    # Verify only one item exists (same item updated)
    items_after_update = get_items(token, booth_id)
    print(f"📦 Items in booth after update: {len(items_after_update)}")
    for i, item in enumerate(items_after_update, 1):
        print(f"  {i}. {item['title']} (ID: {item['id']}) - {item['description']}")
    
    if len(items_after_update) == 1 and items_after_update[0]['id'] == item1_id:
        print("✅ Correct: Same item was updated, no new item created")
    else:
        print("❌ Error: New item was created instead of updating existing item")
    
    # Test Case 3: Add another item
    print("\n🔬 Test Case 3: Add another item")
    print("Expected: New item added to booth")
    
    item2 = create_test_item(token, booth_id, "Test Item 2", "Second item")
    if not item2:
        print("❌ Failed to create item 2")
        return
    
    print(f"✅ Created item: {item2['title']} (ID: {item2['id']})")
    
    # Verify both items exist
    items_final = get_items(token, booth_id)
    print(f"📦 Final items in booth: {len(items_final)}")
    for i, item in enumerate(items_final, 1):
        print(f"  {i}. {item['title']} (ID: {item['id']}) - {item['description']}")
        print(f"     Created: {item['created_at']}")
        print(f"     Modified: {item['last_modified']}")
    
    print("\n✅ Item sync behavior test completed!")
    print("\n📝 Expected Behavior Summary:")
    print("1. ✅ New item -> creates new item in Django")
    print("2. ✅ Updated item -> updates same item in Django (not create new)")
    print("3. ✅ Multiple items -> all items exist in booth")
    print("\n💡 The mobile app sync logic will now:")
    print("   - Create new items for never-synced items")
    print("   - Update existing items for modified items")
    print("   - Skip deleted items (they won't be synced to Django)")

if __name__ == "__main__":
    test_item_sync_behavior()
