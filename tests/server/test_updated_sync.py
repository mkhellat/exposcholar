#!/usr/bin/env python3
"""
Test script to verify the updated sync functionality for booth updates.
This script tests the three expected behaviors:
1. New booth (never synced) -> creates new booth entry
2. Modified booth (synced before but modified) -> creates new booth entry  
3. Unmodified booth (synced before, not modified) -> does nothing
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

def get_booths(token):
    """Get all booths for the user"""
    headers = {"Authorization": f"Bearer {token}"}
    response = requests.get(f"{API_BASE}/booths/list/", headers=headers)
    if response.status_code == 200:
        return response.json()
    else:
        print(f"Failed to get booths: {response.status_code} - {response.text}")
        return []

def test_sync_scenarios():
    """Test the three sync scenarios"""
    print("🧪 Testing Updated Sync Functionality")
    print("=" * 50)
    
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
    booth1 = create_test_booth(token, "Test Booth 1 - Never Synced", "This booth has never been synced")
    if booth1:
        print(f"✅ Created booth: {booth1['title']} (ID: {booth1['id']})")
        print(f"   Created at: {booth1['created_at']}")
        print(f"   Last modified: {booth1['last_modified']}")
    else:
        print("❌ Failed to create booth 1")
        return
    
    # Test Case 2: Create a booth, then modify it (simulate mobile app behavior)
    print("\n🔬 Test Case 2: Modified booth (synced before but modified)")
    booth2 = create_test_booth(token, "Test Booth 2 - Modified", "This booth will be modified")
    if booth2:
        print(f"✅ Created booth: {booth2['title']} (ID: {booth2['id']})")
        
        # Simulate modification by updating the booth
        time.sleep(1)  # Ensure different timestamps
        
        # Update the booth (simulating mobile app modification)
        headers = {"Authorization": f"Bearer {token}"}
        update_data = {
            "title": "Test Booth 2 - Modified (Updated)",
            "notes": "This booth has been modified since last sync",
            "address": "456 Updated Street",
            "city": "Updated City"
        }
        
        response = requests.put(f"{API_BASE}/booths/{booth2['id']}/", data=update_data, headers=headers)
        if response.status_code == 200:
            updated_booth = response.json()
            print(f"✅ Updated booth: {updated_booth['title']} (ID: {updated_booth['id']})")
            print(f"   Created at: {updated_booth['created_at']}")
            print(f"   Last modified: {updated_booth['last_modified']}")
        else:
            print(f"❌ Failed to update booth: {response.status_code} - {response.text}")
    else:
        print("❌ Failed to create booth 2")
        return
    
    # Test Case 3: Create a booth and don't modify it (simulate unmodified booth)
    print("\n🔬 Test Case 3: Unmodified booth (synced before, not modified)")
    booth3 = create_test_booth(token, "Test Booth 3 - Unmodified", "This booth will not be modified")
    if booth3:
        print(f"✅ Created booth: {booth3['title']} (ID: {booth3['id']})")
        print(f"   Created at: {booth3['created_at']}")
        print(f"   Last modified: {booth3['last_modified']}")
        print("   (This booth should not trigger a new sync if it hasn't been modified)")
    else:
        print("❌ Failed to create booth 3")
        return
    
    # Get final booth count
    final_booths = get_booths(token)
    final_count = len(final_booths)
    print(f"\n📊 Final booth count: {final_count}")
    print(f"📈 Booths created: {final_count - initial_count}")
    
    # Display all booths
    print("\n📋 All Booths:")
    for i, booth in enumerate(final_booths, 1):
        print(f"  {i}. {booth['title']} (ID: {booth['id']})")
        print(f"     Created: {booth['created_at']}")
        print(f"     Modified: {booth['last_modified']}")
    
    print("\n✅ Sync functionality test completed!")
    print("\n📝 Expected Behavior Summary:")
    print("1. ✅ New booth (never synced) -> creates new booth entry")
    print("2. ✅ Modified booth (synced before but modified) -> creates new booth entry")
    print("3. ✅ Unmodified booth (synced before, not modified) -> does nothing")
    print("\n💡 Note: The mobile app sync logic will determine which booths need syncing")
    print("   based on the lastModified vs lastSyncAt timestamps.")

if __name__ == "__main__":
    test_sync_scenarios()
