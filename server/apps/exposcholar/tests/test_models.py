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
Unit tests for ExpoScholar models.
"""
from decimal import Decimal

from django.contrib.auth import get_user_model
from django.core.exceptions import ValidationError
from django.test import TestCase
from django.utils import timezone

from ..models import (Booth, BoothImage, Category, Contact, ContainerType,
                      Country, Item, ItemImage, Order, OrderItem,
                      ShippingRate)

User = get_user_model()


class CountryModelTest(TestCase):
    """Test cases for Country model."""
    
    def setUp(self):
        self.user = User.objects.create_user(
            email='testuser@example.com',
            password='testpass123'
        )
    
    def test_create_system_country(self):
        """Test creating a system country."""
        country = Country.objects.create(
            name='United States',
            code='US',
            flag_emoji='🇺🇸',
            region='North America',
            is_system_country=True
        )
        self.assertEqual(country.name, 'United States')
        self.assertTrue(country.is_system_country)
        self.assertIsNone(country.created_by)
    
    def test_create_user_country(self):
        """Test creating a user-specific country."""
        country = Country.objects.create(
            name='My Custom Country',
            code='MC',
            created_by=self.user
        )
        self.assertEqual(country.created_by, self.user)
        self.assertFalse(country.is_system_country)
        self.assertTrue(country.is_user_created)
    
    def test_can_edit_method(self):
        """Test can_edit method."""
        system_country = Country.objects.create(
            name='Canada',
            code='CA',
            is_system_country=True
        )
        user_country = Country.objects.create(
            name='User Country',
            code='UC',
            created_by=self.user
        )
        
        # User can edit their own country
        self.assertTrue(user_country.can_edit(self.user))
        
        # User cannot edit system country (unless staff/superuser)
        self.assertFalse(system_country.can_edit(self.user))
    
    def test_unique_constraint_system_countries(self):
        """Test unique constraint for system countries."""
        Country.objects.create(name='Test Country', code='TC', is_system_country=True)
        
        # Should raise error when creating duplicate system country
        with self.assertRaises(Exception):
            Country.objects.create(name='Test Country', code='TC', is_system_country=True)


class ContainerTypeModelTest(TestCase):
    """Test cases for ContainerType model."""
    
    def test_create_container_type(self):
        """Test creating a container type."""
        container = ContainerType.objects.create(
            name='20ft Standard',
            volume=Decimal('33.00'),
            description='Standard 20-foot container'
        )
        self.assertEqual(container.name, '20ft Standard')
        self.assertEqual(container.volume, Decimal('33.00'))
    
    def test_container_volume_validator(self):
        """Test volume validator."""
        container = ContainerType(
            name='Test Container',
            volume=Decimal('-10.00')
        )
        with self.assertRaises(ValidationError):
            container.full_clean()


class BoothModelTest(TestCase):
    """Test cases for Booth model."""
    
    def setUp(self):
        self.user = User.objects.create_user(
            email='boothuser@example.com',
            password='testpass123'
        )
        self.country = Country.objects.create(
            name='Test Country',
            code='TC'
        )
    
    def test_create_booth(self):
        """Test creating a booth."""
        booth = Booth.objects.create(
            user=self.user,
            title='Test Booth',
            country=self.country,
            event_name='Test Event'
        )
        self.assertEqual(booth.user, self.user)
        self.assertEqual(booth.title, 'Test Booth')
        self.assertIsNotNone(booth.created_at)
    
    def test_booth_primary_image(self):
        """Test booth primary image property."""
        booth = Booth.objects.create(user=self.user, title='Test')
        
        # No images yet
        self.assertIsNone(booth.primary_image)
    
    def test_booth_save_updates_last_modified(self):
        """Test that saving booth updates last_modified."""
        booth = Booth.objects.create(user=self.user, title='Test')
        original_modified = booth.last_modified
        
        # Wait a bit and save again
        booth.title = 'Updated Test'
        booth.save()
        
        self.assertGreaterEqual(booth.last_modified, original_modified)


class ItemModelTest(TestCase):
    """Test cases for Item model."""
    
    def setUp(self):
        self.user = User.objects.create_user(
            email='itemuser@example.com',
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
        """Test creating an item."""
        item = Item.objects.create(
            booth=self.booth,
            title='Test Item',
            unit_price=Decimal('100.00'),
            min_order_quantity=10
        )
        self.assertEqual(item.booth, self.booth)
        self.assertEqual(item.title, 'Test Item')
        self.assertEqual(item.unit_price, Decimal('100.00'))
    
    def test_item_with_categories(self):
        """Test item with categories."""
        item = Item.objects.create(
            booth=self.booth,
            title='Test Item'
        )
        item.categories.add(self.category)
        
        self.assertIn(self.category, item.categories.all())
    
    def test_item_validators(self):
        """Test item field validators."""
        item = Item(
            booth=self.booth,
            title='Test',
            unit_price=Decimal('-10.00')  # Invalid negative price
        )
        with self.assertRaises(ValidationError):
            item.full_clean()
    
    def test_get_min_package_quantity(self):
        """Test min package quantity calculation."""
        item = Item.objects.create(
            booth=self.booth,
            min_order_quantity=100,
            pieces_per_box=12
        )
        # 100 / 12 = 8.33, rounded up = 9
        self.assertEqual(item.get_min_package_quantity(), 9)
        # Test property alias
        self.assertEqual(item.min_package_quantity, 9)
    
    def test_min_package_quantity_perfect_division(self):
        """Test min package quantity when MOQ divides evenly."""
        item = Item.objects.create(
            booth=self.booth,
            min_order_quantity=100,
            pieces_per_box=5  # Divides evenly
        )
        # 100 / 5 = 20 exactly
        self.assertEqual(item.min_package_quantity, 20)
    
    def test_min_package_quantity_no_pieces_per_box(self):
        """Test when pieces_per_box is not set."""
        item = Item.objects.create(
            booth=self.booth,
            min_order_quantity=50
            # pieces_per_box not set (None or 0)
        )
        # Should return MOQ directly
        self.assertEqual(item.min_package_quantity, 50)


class OrderModelTest(TestCase):
    """Test cases for Order model."""
    
    def setUp(self):
        self.user = User.objects.create_user(
            email='orderuser@example.com',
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
    
    def test_create_order(self):
        """Test creating an order."""
        order = Order.objects.create(
            user=self.user,
            event_name='Test Event',
            shipping_container=self.container
        )
        self.assertEqual(order.user, self.user)
        self.assertEqual(order.status, 'open')
        self.assertEqual(order.subtotal, Decimal('0.00'))
    
    def test_calculate_totals(self):
        """Test order total calculation."""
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
            quantity=2,
            unit_price=item.unit_price
        )
        
        order.calculate_totals()
        self.assertEqual(order.subtotal, Decimal('100.00'))


class OrderItemModelTest(TestCase):
    """Test cases for OrderItem model."""
    
    def setUp(self):
        self.user = User.objects.create_user(
            email='orderitemuser@example.com',
            password='testpass123'
        )
        self.booth = Booth.objects.create(user=self.user, title='Test')
        self.item = Item.objects.create(
            booth=self.booth,
            title='Test Item',
            unit_price=Decimal('100.00'),
            package_volume=Decimal('0.5')
        )
        self.order = Order.objects.create(
            user=self.user,
            event_name='Test Event'
        )
    
    def test_create_order_item(self):
        """Test creating an order item."""
        order_item = OrderItem.objects.create(
            order=self.order,
            item=self.item,
            quantity=5,
            unit_price=self.item.unit_price
        )
        self.assertEqual(order_item.quantity, 5)
        self.assertEqual(order_item.unit_price, Decimal('100.00'))
    
    def test_total_price_property(self):
        """Test total_price property without pieces_per_box."""
        order_item = OrderItem.objects.create(
            order=self.order,
            item=self.item,
            quantity=3,
            unit_price=Decimal('50.00')
        )
        # Formula: unit_price × quantity × pieces_per_box (default 1)
        # $50.00 × 3 × 1 = $150.00
        self.assertEqual(order_item.total_price, Decimal('150.00'))
    
    def test_total_price_property_with_pieces_per_box(self):
        """Test total_price property with pieces_per_box."""
        # Create item with pieces_per_box
        item_with_boxes = Item.objects.create(
            booth=self.booth,
            title='Boxed Item',
            unit_price=Decimal('10.00'),
            package_volume=Decimal('0.5'),
            pieces_per_box=12  # 12 items per box
        )
        
        order_item = OrderItem.objects.create(
            order=self.order,
            item=item_with_boxes,
            quantity=5,  # 5 packages
            unit_price=Decimal('10.00')
        )
        
        # Formula: unit_price × quantity × pieces_per_box
        # $10.00 × 5 × 12 = $600.00
        self.assertEqual(order_item.total_price, Decimal('600.00'))
    
    def test_calculated_total_volume(self):
        """
        Test calculated_total_volume property.
        
        Volume = package_quantity × package_volume (CBM)
        """
        order_item = OrderItem.objects.create(
            order=self.order,
            item=self.item,
            quantity=4,  # 4 packages
            unit_price=self.item.unit_price
        )
        # 4 packages × 0.5 CBM = 2.0 CBM
        self.assertEqual(order_item.calculated_total_volume, Decimal('2.0'))
    
    def test_total_items_count(self):
        """
        Test total_items_count property.
        
        Total items = package_quantity × pieces_per_box
        """
        # Create item with pieces_per_box
        item_with_boxes = Item.objects.create(
            booth=self.booth,
            title='Boxed Item',
            unit_price=Decimal('50.00'),
            package_volume=Decimal('0.5'),
            pieces_per_box=12  # 12 items per box
        )
        
        order_item = OrderItem.objects.create(
            order=self.order,
            item=item_with_boxes,
            quantity=10,  # 10 packages
            unit_price=item_with_boxes.unit_price
        )
        
        # 10 packages × 12 items/package = 120 items
        self.assertEqual(order_item.total_items_count, 120)


class CategoryModelTest(TestCase):
    """Test cases for Category model."""
    
    def setUp(self):
        self.user = User.objects.create_user(
            email='catuser@example.com',
            password='testpass123'
        )
    
    def test_create_category(self):
        """Test creating a category."""
        category = Category.objects.create(
            user=self.user,
            name='Electronics',
            description='Electronic items'
        )
        self.assertEqual(category.name, 'Electronics')
        self.assertEqual(category.user, self.user)
    
    def test_unique_constraint(self):
        """Test unique constraint per user."""
        Category.objects.create(user=self.user, name='Test')
        
        # Should raise error for duplicate
        with self.assertRaises(Exception):
            Category.objects.create(user=self.user, name='Test')


class ContactModelTest(TestCase):
    """Test cases for Contact model."""
    
    def setUp(self):
        self.user = User.objects.create_user(
            email='contactuser@example.com',
            password='testpass123'
        )
        self.booth = Booth.objects.create(user=self.user, title='Test')
    
    def test_create_contact(self):
        """Test creating a contact."""
        contact = Contact.objects.create(
            booth=self.booth,
            first_name='John',
            last_name='Doe',
            email='john@example.com'
        )
        self.assertEqual(contact.first_name, 'John')
        self.assertEqual(str(contact), 'John Doe')
    
    def test_primary_contact_uniqueness(self):
        """Test that only one primary contact exists per booth."""
        contact1 = Contact.objects.create(
            booth=self.booth,
            first_name='John',
            last_name='Doe',
            email='john@example.com',
            is_primary=True
        )
        
        contact2 = Contact.objects.create(
            booth=self.booth,
            first_name='Jane',
            last_name='Smith',
            email='jane@example.com',
            is_primary=True
        )
        
        # contact1 should no longer be primary
        contact1.refresh_from_db()
        self.assertFalse(contact1.is_primary)
        self.assertTrue(contact2.is_primary)

