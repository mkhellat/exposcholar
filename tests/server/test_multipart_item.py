#!/usr/bin/env python3
"""
Test script to test multipart item creation (simulating Flutter app)
"""

import requests
import json

def test_multipart_item_creation():
    print("=== Testing Multipart Item Creation ===\n")
    
    # Get authentication token
    auth_url = "http://127.0.0.1:8000/api/v1/token/"
    auth_data = {
        "email": "mhmdmasoumi@gmail.com",
        "password": "Chkp!234"
    }
    
    try:
        auth_response = requests.post(auth_url, json=auth_data)
        if auth_response.status_code == 200:
            token_data = auth_response.json()
            access_token = token_data['access']
            print("✓ Authentication successful")
        else:
            print(f"✗ Authentication failed: {auth_response.status_code}")
            return
    except Exception as e:
        print(f"✗ Authentication error: {e}")
        return
    
    # Test multipart request (simulating Flutter app)
    print("\n=== Testing Multipart Request ===")
    
    # Get a booth ID
    booths_response = requests.get(
        "http://127.0.0.1:8000/api/v1/booths/list/",
        headers={'Authorization': f'Bearer {access_token}'}
    )
    
    if booths_response.status_code == 200:
        booths = booths_response.json()
        booth_id = booths[0]['id']  # Use first booth
        print(f"✓ Using booth ID: {booth_id}")
        
        # Create multipart request
        url = f"http://127.0.0.1:8000/api/v1/booths/{booth_id}/items/"
        headers = {'Authorization': f'Bearer {access_token}'}
        
        # Test data (as strings, like Flutter app sends)
        data = {
            'title': 'Multipart Test Item',
            'description': 'Test item created via multipart request',
            'notes': 'Multipart test',
            'unit_price': '19.99',
            'length': '15.0',
            'width': '10.0',
            'height': '5.0',
            'weight': '3.0',
            'min_order_quantity': '1'
        }
        
        try:
            response = requests.post(url, data=data, headers=headers)
            print(f"Multipart request status: {response.status_code}")
            
            if response.status_code == 201:
                item_data = response.json()
                print("✓ Multipart item creation successful!")
                print(f"Created item ID: {item_data.get('id')}")
                print(f"Item title: {item_data.get('title')}")
            else:
                print(f"✗ Multipart item creation failed: {response.status_code}")
                print(f"Response: {response.text}")
                
        except Exception as e:
            print(f"✗ Multipart request error: {e}")
    
    # Test JSON request for comparison
    print("\n=== Testing JSON Request (for comparison) ===")
    
    json_data = {
        'title': 'JSON Test Item',
        'description': 'Test item created via JSON request',
        'notes': 'JSON test',
        'unit_price': 24.99,  # As number, not string
        'length': 20.0,
        'width': 12.0,
        'height': 8.0,
        'weight': 4.0,
        'min_order_quantity': 1
    }
    
    json_headers = {
        'Authorization': f'Bearer {access_token}',
        'Content-Type': 'application/json'
    }
    
    try:
        json_response = requests.post(url, json=json_data, headers=json_headers)
        print(f"JSON request status: {json_response.status_code}")
        
        if json_response.status_code == 201:
            item_data = json_response.json()
            print("✓ JSON item creation successful!")
            print(f"Created item ID: {item_data.get('id')}")
            print(f"Item title: {item_data.get('title')}")
        else:
            print(f"✗ JSON item creation failed: {json_response.status_code}")
            print(f"Response: {json_response.text}")
            
    except Exception as e:
        print(f"✗ JSON request error: {e}")

if __name__ == "__main__":
    test_multipart_item_creation()
