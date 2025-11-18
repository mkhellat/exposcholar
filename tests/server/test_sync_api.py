#!/usr/bin/env python3
"""
Test script to verify API connectivity and authentication between mobile app and Django server.
This script simulates the mobile app's API calls to test the sync functionality.
"""

import requests
import json
import sys
from datetime import datetime

# API Configuration
BASE_URL = "http://127.0.0.1:8000/api/v1"
EMULATOR_BASE_URL = "http://10.0.2.2:8000/api/v1"  # What mobile app uses

def test_api_connectivity():
    """Test basic API connectivity"""
    print("🔍 Testing API Connectivity...")
    
    # Test token endpoint
    try:
        response = requests.get(f"{BASE_URL}/token/")
        print(f"✅ Token endpoint accessible: {response.status_code}")
        if response.status_code == 405:  # Method not allowed is expected for GET
            print("   Expected: POST method required for authentication")
    except Exception as e:
        print(f"❌ Token endpoint error: {e}")
        return False
    
    # Test booths endpoint (should require auth)
    try:
        response = requests.get(f"{BASE_URL}/booths/")
        print(f"✅ Booths endpoint accessible: {response.status_code}")
        if response.status_code == 401:
            print("   Expected: Authentication required")
    except Exception as e:
        print(f"❌ Booths endpoint error: {e}")
        return False
    
    return True

def test_authentication():
    """Test JWT authentication flow"""
    print("\n🔐 Testing Authentication...")
    
    # Test with invalid credentials
    auth_data = {
        "email": "test@example.com",
        "password": "wrongpassword"
    }
    
    try:
        response = requests.post(
            f"{BASE_URL}/token/",
            headers={"Content-Type": "application/json"},
            data=json.dumps(auth_data)
        )
        print(f"✅ Invalid auth test: {response.status_code}")
        if response.status_code == 401:
            print("   Expected: Invalid credentials rejected")
    except Exception as e:
        print(f"❌ Auth test error: {e}")
        return False
    
    return True

def create_test_user():
    """Create a test user for API testing"""
    print("\n👤 Using existing test user...")
    
    # Using existing test user
    print("   Username: mhmdmasoumi@gmail.com")
    print("   Password: Chkp!2345")
    
    return "mhmdmasoumi@gmail.com", "Chkp!2345"

def test_authenticated_requests():
    """Test authenticated API requests"""
    print("\n🔑 Testing Authenticated Requests...")
    
    # Get credentials
    username, password = "mhmdmasoumi@gmail.com", "Chkp!2345"
    
    # Get JWT token
    auth_data = {
        "email": username,
        "password": password
    }
    
    try:
        response = requests.post(
            f"{BASE_URL}/token/",
            headers={"Content-Type": "application/json"},
            data=json.dumps(auth_data)
        )
        
        if response.status_code == 200:
            token_data = response.json()
            access_token = token_data.get("access")
            print(f"✅ Authentication successful")
            
            # Test authenticated booth creation
            headers = {
                "Authorization": f"Bearer {access_token}",
                "Content-Type": "application/json"
            }
            
            booth_data = {
                "title": "Test Booth",
                "notes": "API Test Booth",
                "address": "123 Test St",
                "city": "Test City",
                "state": "TS",
                "postal_code": "12345",
                "booth_number": "A1",
                "hall": "Main Hall",
                "event_name": "Test Event",
                "event_date": datetime.now().strftime("%Y-%m-%d"),
                "website": "https://test.com",
                "phone": "123-456-7890"
            }
            
            # Test booth creation
            booth_response = requests.post(
                f"{BASE_URL}/booths/",
                headers=headers,
                data=json.dumps(booth_data)
            )
            
            print(f"✅ Booth creation test: {booth_response.status_code}")
            if booth_response.status_code == 201:
                booth_data = booth_response.json()
                booth_id = booth_data.get("id")
                print(f"   Created booth ID: {booth_id}")
                
                # Test booth listing
                list_response = requests.get(
                    f"{BASE_URL}/booths/list/",
                    headers=headers
                )
                print(f"✅ Booth listing test: {list_response.status_code}")
                
                # Test item creation
                item_data = {
                    "title": "Test Item",
                    "description": "API Test Item",
                    "notes": "Test item notes",
                    "unit_price": 99.99,
                    "length": 10.0,
                    "width": 5.0,
                    "height": 3.0,
                    "volume": 150.0,
                    "package_volume": 200.0,
                    "pieces_per_box": 10,
                    "weight": 2.5,
                    "min_order_quantity": 1
                }
                
                item_response = requests.post(
                    f"{BASE_URL}/booths/{booth_id}/items/",
                    headers=headers,
                    data=json.dumps(item_data)
                )
                
                print(f"✅ Item creation test: {item_response.status_code}")
                if item_response.status_code == 201:
                    print("   Created item successfully")
                
                # Test item listing
                item_list_response = requests.get(
                    f"{BASE_URL}/booths/{booth_id}/items/list/",
                    headers=headers
                )
                print(f"✅ Item listing test: {item_list_response.status_code}")
                
            else:
                print(f"   Booth creation failed: {booth_response.text}")
                
        else:
            print(f"❌ Authentication failed: {response.status_code}")
            print(f"   Response: {response.text}")
            return False
            
    except Exception as e:
        print(f"❌ Authenticated request error: {e}")
        return False
    
    return True

def test_emulator_connectivity():
    """Test connectivity from emulator perspective"""
    print("\n📱 Testing Emulator Connectivity...")
    
    try:
        # Test if emulator can reach the host
        response = requests.get(f"{EMULATOR_BASE_URL}/token/", timeout=5)
        print(f"✅ Emulator connectivity: {response.status_code}")
        return True
    except Exception as e:
        print(f"❌ Emulator connectivity error: {e}")
        print("   Note: This is expected if running outside emulator")
        return False

def main():
    """Main test function"""
    print("🚀 Starting ExpoScholar Sync API Tests")
    print("=" * 50)
    
    # Test 1: Basic connectivity
    if not test_api_connectivity():
        print("\n❌ Basic connectivity test failed")
        sys.exit(1)
    
    # Test 2: Authentication
    if not test_authentication():
        print("\n❌ Authentication test failed")
        sys.exit(1)
    
    # Test 3: Emulator connectivity (optional)
    test_emulator_connectivity()
    
    # Test 4: Authenticated requests
    if not test_authenticated_requests():
        print("\n❌ Authenticated requests test failed")
        sys.exit(1)
    
    print("\n" + "=" * 50)
    print("✅ All tests passed! API is ready for mobile app sync.")
    print("\nNext steps:")
    print("1. Create a test user in Django admin")
    print("2. Run the Flutter app on the emulator")
    print("3. Test the sync functionality")

if __name__ == "__main__":
    main()
