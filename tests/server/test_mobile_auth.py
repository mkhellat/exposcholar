#!/usr/bin/env python3
"""
Test script to verify mobile app authentication functionality.
This simulates the mobile app's authentication requests to test login validation.
"""

import requests
import json
import time

# API Configuration
BASE_URL = "http://127.0.0.1:8000/api/v1"
EMULATOR_BASE_URL = "http://10.0.2.2:8000/api/v1"  # What mobile app uses

def test_invalid_credentials():
    """Test authentication with invalid credentials"""
    print("🔐 Testing Invalid Credentials...")
    
    test_cases = [
        {"email": "nonexistent@test.com", "password": "wrongpassword", "description": "Non-existent email"},
        {"email": "mhmdmasoumi@gmail.com", "password": "wrongpassword", "description": "Valid email, wrong password"},
        {"email": "invalid-email", "password": "Chkp!2345", "description": "Invalid email format"},
        {"email": "", "password": "Chkp!2345", "description": "Empty email"},
        {"email": "mhmdmasoumi@gmail.com", "password": "", "description": "Empty password"},
    ]
    
    for i, test_case in enumerate(test_cases, 1):
        print(f"\n  Test {i}: {test_case['description']}")
        try:
            response = requests.post(
                f"{BASE_URL}/token/",
                headers={"Content-Type": "application/json"},
                data=json.dumps({
                    "email": test_case["email"],
                    "password": test_case["password"]
                }),
                timeout=10
            )
            
            if response.status_code == 400:
                print(f"    ✅ Correctly rejected (400): {response.json().get('detail', 'Invalid credentials')}")
            elif response.status_code == 401:
                print(f"    ✅ Correctly rejected (401): {response.json().get('detail', 'Invalid credentials')}")
            else:
                print(f"    ❌ Unexpected response ({response.status_code}): {response.text}")
                
        except Exception as e:
            print(f"    ❌ Error: {e}")
    
    return True

def test_valid_credentials():
    """Test authentication with valid credentials"""
    print("\n🔐 Testing Valid Credentials...")
    
    try:
        response = requests.post(
            f"{BASE_URL}/token/",
            headers={"Content-Type": "application/json"},
            data=json.dumps({
                "email": "mhmdmasoumi@gmail.com",
                "password": "Chkp!2345"
            }),
            timeout=10
        )
        
        if response.status_code == 200:
            data = response.json()
            if "access" in data and "refresh" in data:
                print("    ✅ Valid credentials accepted")
                print(f"    ✅ Access token received: {data['access'][:20]}...")
                print(f"    ✅ Refresh token received: {data['refresh'][:20]}...")
                return data
            else:
                print("    ❌ Missing tokens in response")
                return None
        else:
            print(f"    ❌ Unexpected response ({response.status_code}): {response.text}")
            return None
            
    except Exception as e:
        print(f"    ❌ Error: {e}")
        return None

def test_authenticated_requests(token_data):
    """Test authenticated API requests"""
    print("\n🔑 Testing Authenticated Requests...")
    
    if not token_data:
        print("    ❌ No valid token available")
        return False
    
    access_token = token_data["access"]
    headers = {
        "Authorization": f"Bearer {access_token}",
        "Content-Type": "application/json"
    }
    
    # Test booth listing
    try:
        response = requests.get(f"{BASE_URL}/booths/list/", headers=headers, timeout=10)
        if response.status_code == 200:
            booths = response.json()
            print(f"    ✅ Booth listing successful: {len(booths)} booths found")
        else:
            print(f"    ❌ Booth listing failed ({response.status_code}): {response.text}")
            return False
    except Exception as e:
        print(f"    ❌ Booth listing error: {e}")
        return False
    
    # Test booth creation
    try:
        booth_data = {
            "title": "Mobile Auth Test Booth",
            "notes": "Created during authentication testing",
            "address": "123 Test Street",
            "city": "Test City",
            "state": "TS",
            "postal_code": "12345",
            "booth_number": "A1",
            "hall": "Test Hall",
            "event_name": "Auth Test Event",
            "event_date": "2024-12-20",
            "website": "https://test.com",
            "phone": "555-0123"
        }
        
        response = requests.post(f"{BASE_URL}/booths/", headers=headers, data=json.dumps(booth_data), timeout=10)
        if response.status_code == 201:
            booth = response.json()
            print(f"    ✅ Booth creation successful: ID {booth['id']}")
            return booth
        else:
            print(f"    ❌ Booth creation failed ({response.status_code}): {response.text}")
            return False
    except Exception as e:
        print(f"    ❌ Booth creation error: {e}")
        return False

def test_emulator_connectivity():
    """Test connectivity from emulator perspective"""
    print("\n📱 Testing Emulator Connectivity...")
    
    try:
        # Test basic connectivity
        response = requests.get(f"{EMULATOR_BASE_URL}/token/", timeout=5)
        print(f"    ✅ Emulator can reach API: {response.status_code}")
        
        # Test authentication from emulator perspective
        auth_response = requests.post(
            f"{EMULATOR_BASE_URL}/token/",
            headers={"Content-Type": "application/json"},
            data=json.dumps({
                "email": "mhmdmasoumi@gmail.com",
                "password": "Chkp!2345"
            }),
            timeout=10
        )
        
        if auth_response.status_code == 200:
            print("    ✅ Authentication works from emulator perspective")
            return True
        else:
            print(f"    ❌ Authentication failed from emulator ({auth_response.status_code})")
            return False
            
    except Exception as e:
        print(f"    ❌ Emulator connectivity error: {e}")
        return False

def test_token_refresh(token_data):
    """Test token refresh functionality"""
    print("\n🔄 Testing Token Refresh...")
    
    if not token_data or "refresh" not in token_data:
        print("    ❌ No refresh token available")
        return False
    
    try:
        response = requests.post(
            f"{BASE_URL}/token/refresh/",
            headers={"Content-Type": "application/json"},
            data=json.dumps({"refresh": token_data["refresh"]}),
            timeout=10
        )
        
        if response.status_code == 200:
            new_data = response.json()
            if "access" in new_data:
                print("    ✅ Token refresh successful")
                print(f"    ✅ New access token: {new_data['access'][:20]}...")
                return True
            else:
                print("    ❌ Missing access token in refresh response")
                return False
        else:
            print(f"    ❌ Token refresh failed ({response.status_code}): {response.text}")
            return False
            
    except Exception as e:
        print(f"    ❌ Token refresh error: {e}")
        return False

def main():
    """Main test function"""
    print("🚀 Starting Mobile App Authentication Tests")
    print("=" * 60)
    
    # Test 1: Invalid credentials
    print("\n1. Testing Invalid Credentials")
    print("-" * 40)
    test_invalid_credentials()
    
    # Test 2: Valid credentials
    print("\n2. Testing Valid Credentials")
    print("-" * 40)
    token_data = test_valid_credentials()
    
    # Test 3: Emulator connectivity
    print("\n3. Testing Emulator Connectivity")
    print("-" * 40)
    emulator_ok = test_emulator_connectivity()
    
    # Test 4: Authenticated requests
    if token_data:
        print("\n4. Testing Authenticated Requests")
        print("-" * 40)
        test_authenticated_requests(token_data)
        
        # Test 5: Token refresh
        print("\n5. Testing Token Refresh")
        print("-" * 40)
        test_token_refresh(token_data)
    
    print("\n" + "=" * 60)
    print("✅ Authentication testing complete!")
    print("\nNext steps for mobile app testing:")
    print("1. Open the mobile app on the emulator")
    print("2. Go to Settings section")
    print("3. Try logging in with:")
    print("   - Valid credentials: mhmdmasoumi@gmail.com / Chkp!2345")
    print("   - Invalid credentials: test@invalid.com / wrongpass")
    print("4. Verify that invalid credentials are rejected")
    print("5. Verify that valid credentials allow access to sync features")

if __name__ == "__main__":
    main()
