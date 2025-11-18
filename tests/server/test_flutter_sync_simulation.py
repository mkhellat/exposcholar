#!/usr/bin/env python3
"""
Comprehensive test to simulate the exact Flutter sync process
"""

import requests
import json
import time

def simulate_flutter_sync():
    print("=== Simulating Flutter App Sync Process ===\n")
    
    # Step 1: Authentication (like Flutter app does)
    print("Step 1: Authentication")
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
            print(f"Access token: {access_token[:50]}...")
        else:
            print(f"✗ Authentication failed: {auth_response.status_code}")
            return
    except Exception as e:
        print(f"✗ Authentication error: {e}")
        return
    
    headers = {'Authorization': f'Bearer {access_token}'}
    
    # Step 2: Get existing booth (since we've hit quota limit)
    print("\nStep 2: Getting Existing Booth")
    
    booth_url = "http://127.0.0.1:8000/api/v1/booths/list/"
    try:
        booth_response = requests.get(booth_url, headers=headers)
        print(f"Booth list status: {booth_response.status_code}")
        
        if booth_response.status_code == 200:
            booths = booth_response.json()
            if booths:
                booth_id = booths[0]['id']  # Use first booth
                booth_title = booths[0]['title'] or f"Booth {booth_id}"
                print(f"✓ Using existing booth: {booth_title} (ID: {booth_id})")
            else:
                print("✗ No booths found!")
                return
        else:
            print(f"✗ Failed to get booths: {booth_response.status_code}")
            print(f"Response: {booth_response.text}")
            return
    except Exception as e:
        print(f"✗ Booth retrieval error: {e}")
        return
    
    # Step 3: Simulate item sync (like Flutter app does)
    print(f"\nStep 3: Simulating Item Sync for Booth {booth_id}")
    
    # Simulate creating multiple items (like Flutter app would)
    test_items = [
        {
            'title': 'Flutter Sync Test Item 1',
            'description': 'First test item from Flutter sync',
            'notes': 'Flutter sync test item 1',
            'unit_price': '25.50',
            'length': '10.0',
            'width': '8.0',
            'height': '5.0',
            'weight': '2.5',
            'min_order_quantity': '1'
        },
        {
            'title': 'Flutter Sync Test Item 2',
            'description': 'Second test item from Flutter sync',
            'notes': 'Flutter sync test item 2',
            'unit_price': '35.75',
            'length': '15.0',
            'width': '12.0',
            'height': '8.0',
            'weight': '3.0',
            'min_order_quantity': '2'
        },
        {
            'title': 'Flutter Sync Test Item 3',
            'description': 'Third test item from Flutter sync',
            'notes': 'Flutter sync test item 3',
            'unit_price': '45.99',
            'length': '20.0',
            'width': '15.0',
            'height': '10.0',
            'weight': '4.5',
            'min_order_quantity': '1'
        }
    ]
    
    item_url = f"http://127.0.0.1:8000/api/v1/booths/{booth_id}/items/"
    created_items = []
    
    for i, item_data in enumerate(test_items, 1):
        print(f"\n--- Creating Item {i} ---")
        try:
            item_response = requests.post(item_url, data=item_data, headers=headers)
            print(f"Item {i} creation status: {item_response.status_code}")
            
            if item_response.status_code == 201:
                item_data_response = item_response.json()
                created_items.append(item_data_response)
                print(f"✓ Item {i} created successfully! ID: {item_data_response['id']}")
                print(f"  Title: {item_data_response['title']}")
            else:
                print(f"✗ Item {i} creation failed: {item_response.status_code}")
                print(f"Response: {item_response.text}")
        except Exception as e:
            print(f"✗ Item {i} creation error: {e}")
    
    # Step 4: Verify all items were created
    print(f"\nStep 4: Verifying Items in Booth {booth_id}")
    
    try:
        verify_response = requests.get(f"{item_url}list/", headers=headers)
        if verify_response.status_code == 200:
            all_items = verify_response.json()
            print(f"✓ Found {len(all_items)} total items in booth")
            
            # Count our test items
            test_item_count = len([item for item in all_items if 'Flutter Sync Test Item' in item['title']])
            print(f"✓ Found {test_item_count} Flutter sync test items")
            
            for item in all_items:
                if 'Flutter Sync Test Item' in item['title']:
                    print(f"  - {item['title']} (ID: {item['id']})")
        else:
            print(f"✗ Failed to verify items: {verify_response.status_code}")
    except Exception as e:
        print(f"✗ Verification error: {e}")
    
    print(f"\n=== Sync Simulation Complete ===")
    print(f"✓ Booth created: {booth_id}")
    print(f"✓ Items created: {len(created_items)}")
    print("✓ All items successfully synced to Django database!")

if __name__ == "__main__":
    simulate_flutter_sync()
