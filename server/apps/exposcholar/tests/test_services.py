#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Test suite for tests
#    Copyright (C) 2025 ExpoScholar contributors
#
#    This program is free software; you can redistribute it and/or
#    modify it under the terms of the GNU General Public License as
#    published by the Free Software Foundation; either version 3, or
#    (at your option) any later version.
#
#    This program is distributed in the hope that it will be useful,
#    but WITHOUT ANY WARRANTY; without even the implied warranty of
#    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
#    General Public License for more details.
#
#    You should have received a copy of the GNU General Public License
#    along with this program; if not, write to the Free Software
#    Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
#    02111-1307, USA.
#
#    See also https://www.gnu.org/licenses/gpl.html
#
#    IMPORTANT: This software includes additional non-commercial use
#    restrictions. See the LICENSE file for complete terms.

"""
Unit tests for ExpoScholar services.
"""
from decimal import Decimal

from django.contrib.auth import get_user_model  # pyright: ignore[reportMissingImports]
from django.test import TestCase  # pyright: ignore[reportMissingImports]

from ..models import Booth, Category, ContainerType, Item, Order, OrderItem
from ..services import (BoothService, CategoryService, ItemService,
                        OrderService)
from apps.accounts.models import SubscriptionPlan

User = get_user_model()


class ExpoScholarServiceTestCase(TestCase):
    """Base test case for ExpoScholar service tests with common setup."""
    
    def setUp(self):
        """Set up common test data."""
        # Create the Free subscription plan that's required by the system
        self.free_plan, _ = SubscriptionPlan.objects.get_or_create(
            name="Free",
            defaults={
                'description': 'Free plan with limited booth and item uploads',
                'price_monthly': 0.00,
                'price_yearly': 0.00,
                'max_booths': 5,
                'max_items': 100,
                'is_active': True,
            }
        )


class BoothServiceTest(ExpoScholarServiceTestCase):
    """Test cases for BoothService."""
    
    def setUp(self):
        super().setUp()  # Call parent setUp to create SubscriptionPlan
        self.user = User.objects.create_user(
            email='boothsvc@example.com',
            password='testpass123'
        )
    
    def test_create_booth(self):
        """Test creating a booth via service."""
        booth_data = {
            'title': 'Service Test Booth',
            'event_name': 'Test Event'
        }
        
        booth = BoothService.create_booth(
            user=self.user,
            booth_data=booth_data
        )
        
        self.assertEqual(booth.title, 'Service Test Booth')
        self.assertEqual(booth.user, self.user)
    
    def test_update_booth(self):
        """Test updating a booth via service."""
        booth = Booth.objects.create(
            user=self.user,
            title='Original Title'
        )
        
        updated_data = {
            'title': 'Updated Title',
            'event_name': 'New Event'
        }
        
        updated_booth = BoothService.update_booth(
            booth=booth,
            booth_data=updated_data
        )
        
        self.assertEqual(updated_booth.title, 'Updated Title')
        self.assertEqual(updated_booth.event_name, 'New Event')


class ItemServiceTest(ExpoScholarServiceTestCase):
    """Test cases for ItemService."""
    
    def setUp(self):
        super().setUp()  # Call parent setUp to create SubscriptionPlan
        self.user = User.objects.create_user(
            email='itemsvc@example.com',
            password='testpass123'
        )
        self.booth = Booth.objects.create(
            user=self.user,
            title='Test Booth'
        )
        self.category = Category.objects.create(
            user=self.user,
            name='Test Category'
        )
    
    def test_create_item(self):
        """Test creating an item via service."""
        item_data = {
            'title': 'Service Test Item',
            'unit_price': Decimal('100.00')
        }
        
        item = ItemService.create_item(
            booth=self.booth,
            item_data=item_data,
            categories=[self.category]
        )
        
        self.assertEqual(item.title, 'Service Test Item')
        self.assertIn(self.category, item.categories.all())
    
    def test_can_edit_item(self):
        """Test checking if item can be edited."""
        item = Item.objects.create(
            booth=self.booth,
            title='Test Item',
            unit_price=Decimal('50.00')
        )
        
        # Item should be editable when not in any orders
        can_edit, orders = ItemService.can_edit_item(item)
        self.assertTrue(can_edit)
        self.assertIsNone(orders)
        
        # Create an order with this item
        order = Order.objects.create(
            user=self.user,
            event_name='Test Event'
        )
        OrderItem.objects.create(
            order=order,
            item=item,
            quantity=1,
            unit_price=item.unit_price
        )
        
        # Now item should not be editable
        can_edit, orders = ItemService.can_edit_item(item)
        self.assertFalse(can_edit)
        self.assertIsNotNone(orders)
    
    def test_remove_item_from_orders(self):
        """Test removing item from all orders."""
        item = Item.objects.create(
            booth=self.booth,
            title='Test Item',
            unit_price=Decimal('50.00')
        )
        
        order = Order.objects.create(
            user=self.user,
            event_name='Test Event'
        )
        OrderItem.objects.create(
            order=order,
            item=item,
            quantity=1,
            unit_price=item.unit_price
        )
        
        # Remove item from orders
        count = ItemService.remove_item_from_orders(item)
        
        self.assertEqual(count, 1)
        self.assertFalse(OrderItem.objects.filter(item=item).exists())


class OrderServiceTest(ExpoScholarServiceTestCase):
    """Test cases for OrderService."""
    
    def setUp(self):
        super().setUp()  # Call parent setUp to create SubscriptionPlan
        self.user = User.objects.create_user(
            email='ordersvc@example.com',
            password='testpass123'
        )
        self.booth = Booth.objects.create(
            user=self.user,
            title='Test Booth'
        )
        self.container = ContainerType.objects.create(
            name='20ft',
            volume=Decimal('33.00')
        )
        self.item = Item.objects.create(
            booth=self.booth,
            title='Test Item',
            unit_price=Decimal('100.00'),
            package_volume=Decimal('1.0'),
            min_order_quantity=1
        )
    
    def test_calculate_order_totals(self):
        """Test calculating order totals."""
        order = Order.objects.create(
            user=self.user,
            event_name='Test Event'
        )
        
        OrderItem.objects.create(
            order=order,
            item=self.item,
            quantity=3,
            unit_price=self.item.unit_price
        )
        
        OrderService.calculate_order_totals(order)
        
        self.assertEqual(order.subtotal, Decimal('300.00'))
    
    def test_calculate_total_volume(self):
        """Test calculating total volume."""
        order = Order.objects.create(
            user=self.user,
            event_name='Test Event'
        )
        
        OrderItem.objects.create(
            order=order,
            item=self.item,
            quantity=5,
            unit_price=self.item.unit_price
        )
        
        total_volume = OrderService.calculate_total_volume(order)
        
        # 5 * 1.0 = 5.0
        self.assertEqual(total_volume, Decimal('5.0'))
    
    def test_check_container_capacity(self):
        """Test checking container capacity."""
        order = Order.objects.create(
            user=self.user,
            event_name='Test Event',
            shipping_container=self.container
        )
        
        # Add items that fit
        OrderItem.objects.create(
            order=order,
            item=self.item,
            quantity=10,  # 10 * 1.0 = 10 m³ (fits in 33 m³)
            unit_price=self.item.unit_price
        )
        
        fits, error = OrderService.check_container_capacity(order)
        self.assertTrue(fits)
        self.assertIsNone(error)
        
        # Add more items that exceed capacity
        large_item = Item.objects.create(
            booth=self.booth,
            title='Large Item',
            unit_price=Decimal('200.00'),
            package_volume=Decimal('30.0')
        )
        OrderItem.objects.create(
            order=order,
            item=large_item,
            quantity=1,  # Now total is 40 m³ (exceeds 33 m³)
            unit_price=large_item.unit_price
        )
        
        fits, error = OrderService.check_container_capacity(order)
        self.assertFalse(fits)
        self.assertIsNotNone(error)
    
    def test_add_item_to_order(self):
        """Test adding item to order."""
        order = Order.objects.create(
            user=self.user,
            event_name='Test Event'
        )
        
        success, message, order_item = OrderService.add_item_to_order(
            order=order,
            item=self.item,
            package_quantity=2
        )
        
        self.assertTrue(success)
        self.assertIsNotNone(order_item)
        self.assertEqual(order_item.quantity, 2)
    
    def test_add_item_below_minimum_package_quantity(self):
        """
        Test adding item below minimum package quantity.
        
        Example: MOQ = 100 items, pieces_per_box = 12
        Min packages = ceil(100/12) = 9 packages
        """
        item_with_moq = Item.objects.create(
            booth=self.booth,
            title='MOQ Item',
            unit_price=Decimal('50.00'),
            min_order_quantity=100,  # 100 items
            pieces_per_box=12        # 12 items per box
        )
        
        order = Order.objects.create(
            user=self.user,
            event_name='Test Event'
        )
        
        # Try to add 8 packages (should fail - need at least 9)
        success, message, order_item = OrderService.add_item_to_order(
            order=order,
            item=item_with_moq,
            package_quantity=8  # Below minimum of 9 packages
        )
        
        self.assertFalse(success)
        self.assertIsNone(order_item)
        self.assertIn('9 packages', message)  # Error should mention 9 packages
        
    def test_add_item_at_minimum_package_quantity(self):
        """
        Test adding item at exactly minimum package quantity.
        
        Example: MOQ = 100 items, pieces_per_box = 12
        Min packages = ceil(100/12) = 9 packages
        Total items = 9 × 12 = 108 items (exceeds MOQ, which is OK)
        """
        item_with_moq = Item.objects.create(
            booth=self.booth,
            title='MOQ Item',
            unit_price=Decimal('50.00'),
            min_order_quantity=100,  # 100 items
            pieces_per_box=12,       # 12 items per box
            package_volume=Decimal('0.5')
        )
        
        order = Order.objects.create(
            user=self.user,
            event_name='Test Event'
        )
        
        # Add exactly 9 packages (should succeed)
        success, message, order_item = OrderService.add_item_to_order(
            order=order,
            item=item_with_moq,
            package_quantity=9  # Minimum packages
        )
        
        self.assertTrue(success)
        self.assertIsNotNone(order_item)
        self.assertEqual(order_item.quantity, 9)  # 9 packages
        self.assertEqual(order_item.total_items_count, 108)  # 9 × 12 items


class CategoryServiceTest(ExpoScholarServiceTestCase):
    """Test cases for CategoryService."""
    
    def setUp(self):
        super().setUp()  # Call parent setUp to create SubscriptionPlan
        self.user = User.objects.create_user(
            email='catsvc@example.com',
            password='testpass123'
        )
    
    def test_get_or_create_categories(self):
        """Test getting or creating categories."""
        category_names = ['Electronics', 'Furniture', 'Electronics']  # Duplicate
        
        categories = CategoryService.get_or_create_categories(
            user=self.user,
            category_names=category_names
        )
        
        # Should only create 2 unique categories
        self.assertEqual(len(categories), 3)  # 3 items but 2 unique
        self.assertEqual(Category.objects.filter(user=self.user).count(), 2)

