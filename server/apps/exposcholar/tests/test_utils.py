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
Unit tests for ExpoScholar utilities.
"""
from decimal import Decimal, InvalidOperation
from datetime import timedelta

from django.contrib.auth import get_user_model
from django.test import TestCase

from ..models import Booth, Item
from ..utils import (calculate_min_package_quantity, format_duration,
                     format_file_size, sanitize_decimal_fields,
                     sanitize_item_decimal_fields)

User = get_user_model()


class SanitizeDecimalFieldsTest(TestCase):
    """Test cases for decimal field sanitization."""
    
    def setUp(self):
        self.user = User.objects.create_user(
            email='utilstest@example.com',
            password='testpass123'
        )
        self.booth = Booth.objects.create(
            user=self.user,
            title='Test Booth'
        )
    
    def test_sanitize_item_with_valid_decimals(self):
        """Test sanitizing item with valid decimals."""
        item = Item.objects.create(
            booth=self.booth,
            title='Test Item',
            unit_price=Decimal('100.00'),
            package_volume=Decimal('1.5')
        )
        
        result = sanitize_item_decimal_fields(item)
        
        # Should return the same item unchanged
        self.assertEqual(result.unit_price, Decimal('100.00'))
        self.assertEqual(result.package_volume, Decimal('1.5'))
    
    def test_sanitize_item_with_none_values(self):
        """Test sanitizing item with None values."""
        item = Item.objects.create(
            booth=self.booth,
            title='Test Item'
        )
        
        result = sanitize_item_decimal_fields(item)
        
        # Should not crash with None values
        self.assertIsNotNone(result)


class CalculateMinPackageQuantityTest(TestCase):
    """Test cases for min package quantity calculation."""
    
    def setUp(self):
        self.user = User.objects.create_user(
            email='minqtytest@example.com',
            password='testpass123'
        )
        self.booth = Booth.objects.create(
            user=self.user,
            title='Test Booth'
        )
    
    def test_calculate_with_pieces_per_box(self):
        """Test calculation with pieces_per_box."""
        item = Item.objects.create(
            booth=self.booth,
            title='Test Item',
            min_order_quantity=100,
            pieces_per_box=12
        )
        
        result = calculate_min_package_quantity(item)
        
        # 100 / 12 = 8.33, rounded up = 9
        self.assertEqual(result, 9)
    
    def test_calculate_without_pieces_per_box(self):
        """Test calculation without pieces_per_box."""
        item = Item.objects.create(
            booth=self.booth,
            title='Test Item',
            min_order_quantity=50
        )
        
        result = calculate_min_package_quantity(item)
        
        # Should return MOQ directly
        self.assertEqual(result, 50)
    
    def test_calculate_with_zero_pieces_per_box(self):
        """Test calculation with zero pieces_per_box."""
        item = Item.objects.create(
            booth=self.booth,
            title='Test Item',
            min_order_quantity=50,
            pieces_per_box=0
        )
        
        result = calculate_min_package_quantity(item)
        
        # Should return MOQ directly when pieces_per_box is 0
        self.assertEqual(result, 50)


class FormatFileSizeTest(TestCase):
    """Test cases for file size formatting."""
    
    def test_format_bytes(self):
        """Test formatting bytes."""
        result = format_file_size(512)
        self.assertEqual(result, '512.00 B')
    
    def test_format_kilobytes(self):
        """Test formatting kilobytes."""
        result = format_file_size(2048)
        self.assertEqual(result, '2.00 KB')
    
    def test_format_megabytes(self):
        """Test formatting megabytes."""
        result = format_file_size(5 * 1024 * 1024)
        self.assertEqual(result, '5.00 MB')
    
    def test_format_gigabytes(self):
        """Test formatting gigabytes."""
        result = format_file_size(2 * 1024 * 1024 * 1024)
        self.assertEqual(result, '2.00 GB')
    
    def test_format_none(self):
        """Test formatting None value."""
        result = format_file_size(None)
        self.assertEqual(result, 'Unknown')


class FormatDurationTest(TestCase):
    """Test cases for duration formatting."""
    
    def test_format_minutes_seconds(self):
        """Test formatting minutes and seconds."""
        duration = timedelta(seconds=125)  # 2:05
        result = format_duration(duration)
        self.assertEqual(result, '02:05')
    
    def test_format_hours_minutes_seconds(self):
        """Test formatting hours, minutes, and seconds."""
        duration = timedelta(hours=1, minutes=30, seconds=45)
        result = format_duration(duration)
        self.assertEqual(result, '01:30:45')
    
    def test_format_zero_duration(self):
        """Test formatting zero duration."""
        duration = timedelta(seconds=0)
        result = format_duration(duration)
        self.assertEqual(result, '00:00')
    
    def test_format_none_duration(self):
        """Test formatting None duration."""
        result = format_duration(None)
        self.assertEqual(result, '00:00')

