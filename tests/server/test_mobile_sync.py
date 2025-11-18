#!/usr/bin/env python3
"""
Test script to simulate mobile app sync process
"""

import requests
import json

def test_mobile_sync_simulation():
    print("=== Testing Mobile App Sync Simulation ===\n")
    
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
    
    headers = {
        'Authorization': f'Bearer {access_token}',
        'Content-Type': 'application/json'
    }
    
    # Get booths
    print("\n=== Getting Booths ===")
    booths_response = requests.get("http://127.0.0.1:8000/api/v1/booths/list/", headers=headers)
    if booths_response.status_code == 200:
        booths = booths_response.json()
        print(f"✓ Found {len(booths)} booths")
        
        # Test item creation for each booth
        for booth in booths:
            booth_id = booth['id']
            booth_title = booth['title'] or f"Booth {booth_id}"
            print(f"\n--- Testing Items for {booth_title} (ID: {booth_id}) ---")
            
            # Get existing items
            items_url = f"http://127.0.0.1:8000/api/v1/booths/{booth_id}/items/list/"
            items_response = requests.get(items_url, headers=headers)
            
            if items_response.status_code == 200:
                items = items_response.json()
                print(f"✓ Found {len(items)} existing items")
                
                # Create a test item
                test_item_data = {
                    "title": f"Mobile Sync Test Item for {booth_title}",
                    "description": f"Test item created for booth {booth_id}",
                    "notes": "Created by mobile sync test",
                    "unit_price": 15.99,
                    "length": 12.0,
                    "width": 8.0,
                    "height": 4.0,
                    "weight": 2.0,
                    "min_order_quantity": 1
                }
                
                create_url = f"http://127.0.0.1:8000/api/v1/booths/{booth_id}/items/"
                create_response = requests.post(create_url, json=test_item_data, headers=headers)
                
                if create_response.status_code == 201:
                    created_item = create_response.json()
                    print(f"✓ Successfully created item: {created_item['title']} (ID: {created_item['id']})")
                else:
                    print(f"✗ Failed to create item: {create_response.status_code}")
                    print(f"Response: {create_response.text}")
            else:
                print(f"✗ Failed to get items: {items_response.status_code}")
                print(f"Response: {items_response.text}")
    
    else:
        print(f"✗ Failed to get booths: {booths_response.status_code}")
        print(f"Response: {booths_response.text}")

if __name__ == "__main__":
    test_mobile_sync_simulation()
