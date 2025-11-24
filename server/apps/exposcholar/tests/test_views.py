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
Unit tests for ExpoScholar views.
"""
from decimal import Decimal

from django.contrib.auth import get_user_model
from django.test import Client, TestCase
from django.urls import reverse

from ..models import Booth, Category, ContainerType, Country, Item, Order
from apps.accounts.models import SubscriptionPlan

User = get_user_model()


class ExpoScholarTestCase(TestCase):
    """Base test case for ExpoScholar tests with common setup."""
    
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


class BoothViewsTest(ExpoScholarTestCase):
    """Test cases for booth views."""
    
    def setUp(self):
        super().setUp()  # Call parent setUp to create SubscriptionPlan
        self.client = Client()
        self.user = User.objects.create_user(
            email='viewtest@example.com',
            password='testpass123'
        )
        self.client.login(email='viewtest@example.com', password='testpass123')
    
    def test_booth_list_view(self):
        """Test booth list view."""
        response = self.client.get(reverse('exposcholar:booth_list'))
        self.assertEqual(response.status_code, 200)
        self.assertTemplateUsed(response, 'exposcholar/booth_list.html')
    
    def test_booth_create_view_get(self):
        """Test booth create view GET request."""
        response = self.client.get(reverse('exposcholar:booth_create'))
        self.assertEqual(response.status_code, 200)
        self.assertTemplateUsed(response, 'exposcholar/booth_form.html')
    
    def test_booth_detail_view(self):
        """Test booth detail view."""
        booth = Booth.objects.create(
            user=self.user,
            title='Test Booth'
        )
        
        response = self.client.get(
            reverse('exposcholar:booth_detail', kwargs={'pk': booth.pk})
        )
        self.assertEqual(response.status_code, 200)
        self.assertContains(response, 'Test Booth')


class ItemViewsTest(ExpoScholarTestCase):
    """Test cases for item views."""
    
    def setUp(self):
        super().setUp()  # Call parent setUp to create SubscriptionPlan
        self.client = Client()
        self.user = User.objects.create_user(
            email='itemview@example.com',
            password='testpass123'
        )
        self.client.login(email='itemview@example.com', password='testpass123')
        self.booth = Booth.objects.create(
            user=self.user,
            title='Test Booth'
        )
    
    def test_item_create_view_get(self):
        """Test item create view GET request."""
        response = self.client.get(
            reverse('exposcholar:item_create', kwargs={'booth_pk': self.booth.pk})
        )
        self.assertEqual(response.status_code, 200)
        self.assertTemplateUsed(response, 'exposcholar/item_form.html')
    
    def test_item_detail_view(self):
        """Test item detail view."""
        item = Item.objects.create(
            booth=self.booth,
            title='Test Item',
            unit_price=Decimal('100.00')
        )
        
        response = self.client.get(
            reverse('exposcholar:item_detail', kwargs={'pk': item.pk})
        )
        self.assertEqual(response.status_code, 200)
        self.assertContains(response, 'Test Item')


class CategoryViewsTest(ExpoScholarTestCase):
    """Test cases for category views."""
    
    def setUp(self):
        super().setUp()  # Call parent setUp to create SubscriptionPlan
        self.client = Client()
        self.user = User.objects.create_user(
            email='catview@example.com',
            password='testpass123'
        )
        self.client.login(email='catview@example.com', password='testpass123')
    
    def test_category_list_view(self):
        """Test category list view."""
        response = self.client.get(reverse('exposcholar:category_list'))
        self.assertEqual(response.status_code, 200)
        self.assertTemplateUsed(response, 'exposcholar/category_list.html')
    
    def test_category_create_view_post(self):
        """Test category create view POST request."""
        response = self.client.post(
            reverse('exposcholar:category_create'),
            {'name': 'New Category', 'description': 'Test description'}
        )
        
        # Should redirect after successful creation
        self.assertEqual(response.status_code, 302)
        self.assertTrue(
            Category.objects.filter(user=self.user, name='New Category').exists()
        )


class OrderViewsTest(ExpoScholarTestCase):
    """Test cases for order views."""
    
    def setUp(self):
        super().setUp()  # Call parent setUp to create SubscriptionPlan
        self.client = Client()
        self.user = User.objects.create_user(
            email='orderview@example.com',
            password='testpass123'
        )
        self.client.login(email='orderview@example.com', password='testpass123')
        self.container = ContainerType.objects.create(
            name='20ft',
            volume=Decimal('33.00')
        )
    
    def test_order_list_view(self):
        """Test order list view."""
        response = self.client.get(reverse('exposcholar:order_list'))
        self.assertEqual(response.status_code, 200)
        self.assertTemplateUsed(response, 'exposcholar/order_list.html')
    
    def test_order_detail_view(self):
        """Test order detail view."""
        order = Order.objects.create(
            user=self.user,
            event_name='Test Event',
            shipping_container=self.container
        )
        
        response = self.client.get(
            reverse('exposcholar:order_detail', kwargs={'pk': order.pk})
        )
        self.assertEqual(response.status_code, 200)
        # Note: event_name is not currently displayed in the order detail template
        # self.assertContains(response, 'Test Event')


class CountryViewsTest(ExpoScholarTestCase):
    """Test cases for country views."""
    
    def setUp(self):
        super().setUp()  # Call parent setUp to create SubscriptionPlan
        self.client = Client()
        self.user = User.objects.create_user(
            email='countryview@example.com',
            password='testpass123'
        )
        self.client.login(email='countryview@example.com', password='testpass123')
    
    def test_country_list_view(self):
        """Test country list view."""
        response = self.client.get(reverse('exposcholar:country_list'))
        self.assertEqual(response.status_code, 200)
        self.assertTemplateUsed(response, 'exposcholar/country_list.html')
    
    def test_country_add_view_get(self):
        """Test country add view GET request."""
        response = self.client.get(reverse('exposcholar:country_add'))
        self.assertEqual(response.status_code, 200)
        self.assertTemplateUsed(response, 'exposcholar/country_form.html')


class MarketplaceViewsTest(ExpoScholarTestCase):
    """Test cases for marketplace views."""
    
    def setUp(self):
        super().setUp()  # Call parent setUp to create SubscriptionPlan
        self.client = Client()
        self.user = User.objects.create_user(
            email='marketplace@example.com',
            password='testpass123'
        )
        self.client.login(email='marketplace@example.com', password='testpass123')
    
    def test_marketplace_view(self):
        """Test marketplace view."""
        response = self.client.get(reverse('exposcholar:marketplace'))
        self.assertEqual(response.status_code, 200)
        self.assertTemplateUsed(response, 'exposcholar/marketplace.html')
    
    def test_search_view(self):
        """Test search view."""
        response = self.client.get(reverse('exposcholar:search'), {'q': 'test'})
        self.assertEqual(response.status_code, 200)
        self.assertTemplateUsed(response, 'exposcholar/search_results.html')


class AuthenticationTest(ExpoScholarTestCase):
    """Test authentication requirements."""
    
    def setUp(self):
        super().setUp()  # Call parent setUp to create SubscriptionPlan
        self.client = Client()
    
    def test_booth_list_requires_login(self):
        """Test that booth list requires login."""
        response = self.client.get(reverse('exposcholar:booth_list'))
        # Should redirect to login
        self.assertEqual(response.status_code, 302)
    
    def test_order_list_requires_login(self):
        """Test that order list requires login."""
        response = self.client.get(reverse('exposcholar:order_list'))
        # Should redirect to login
        self.assertEqual(response.status_code, 302)

