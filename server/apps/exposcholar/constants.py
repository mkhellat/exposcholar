#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Constants module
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
Constants for the ExpoScholar application.
Centralized location for magic numbers, strings, and configuration values.

IMPORTANT NOTES:
- Order quantities represent NUMBER OF PACKAGES/BOXES, not individual items
- Volume calculations use: package_quantity × package_volume (CBM)
- MOQ validation: minimum packages = MOQ ÷ pieces_per_box (rounded up)
"""

# Pagination
MARKETPLACE_ITEMS_PER_PAGE = 12
ORDER_LIST_ITEMS_PER_PAGE = 20

# File Upload Limits - Balanced for security and functionality
# Reasonable limits to prevent DoS while allowing large media files
MAX_IMAGE_SIZE_MB = 100  # 100MB max per image
MAX_IMAGE_SIZE_BYTES = MAX_IMAGE_SIZE_MB * 1024 * 1024
MAX_VIDEO_SIZE_MB = 10240  # 10GB max per video (practical limit)
MAX_VIDEO_SIZE_BYTES = MAX_VIDEO_SIZE_MB * 1024 * 1024

# Allowed File Types
ALLOWED_IMAGE_TYPES = ['image/jpeg', 'image/png', 'image/gif', 'image/webp']
ALLOWED_VIDEO_TYPES = ['video/mp4', 'video/quicktime', 'video/x-msvideo', 'video/x-matroska']

# Order Status
ORDER_STATUS_OPEN = 'open'
ORDER_STATUS_FINALIZED = 'finalized'

# Popular Countries for Order Creation (frequently used countries)
POPULAR_COUNTRIES = [
    'United States', 'China', 'Germany', 'Japan', 'United Kingdom',
    'France', 'Italy', 'Canada', 'South Korea', 'India', 'Netherlands',
    'Australia', 'Spain', 'Mexico', 'Belgium', 'Singapore', 'Switzerland',
    'Ireland', 'Poland', 'Sweden', 'Hong Kong', 'Brazil', 'Turkey',
    'Austria', 'Malaysia', 'Norway', 'Denmark', 'Thailand', 'Finland',
    'Philippines', 'Taiwan', 'Israel', 'South Africa', 'Czech Republic',
    'Hungary', 'Portugal', 'Greece', 'Slovakia', 'Romania', 'Chile', 'Iran'
]

# Decimal Fields to Sanitize
ITEM_DECIMAL_FIELDS = ['unit_price', 'package_volume', 'length', 'width', 'height', 'weight']
ORDER_DECIMAL_FIELDS = ['subtotal', 'total_cost', 'shipping_cost']
ORDER_ITEM_DECIMAL_FIELDS = ['unit_price']

# Error Messages
ERROR_BOOTH_QUOTA_EXCEEDED = "You've reached your booth limit. Please upgrade your subscription to create more booths."
ERROR_ITEM_QUOTA_EXCEEDED = "You've reached your item limit. Please upgrade your subscription to create more items."
ERROR_PERMISSION_DENIED = "You don't have permission to perform this action."
ERROR_ITEM_IN_USE = "Item cannot be edited because it is being used in one or more orders"
ERROR_ORDER_EMPTY = "Cannot finalize an empty order. Please add items first."
ERROR_CONTAINER_CAPACITY_EXCEEDED = "Total item volume exceeds the selected container's capacity."
ERROR_MIN_ORDER_QUANTITY = "Minimum order quantity is {min_quantity}"
ERROR_INVALID_DECIMAL = "Invalid decimal value"
ERROR_IMAGE_TOO_LARGE = "Image size cannot exceed {size}MB"
ERROR_INVALID_FILE_TYPE = "Only {types} files are allowed"

# Success Messages
SUCCESS_BOOTH_CREATED = "Booth created successfully."
SUCCESS_BOOTH_UPDATED = "Booth updated successfully!"
SUCCESS_BOOTH_DELETED = "Booth deleted successfully."
SUCCESS_ITEM_CREATED = "Item added successfully."
SUCCESS_ITEM_UPDATED = "Item updated successfully!"
SUCCESS_ITEM_DELETED = "Item deleted successfully."
SUCCESS_CATEGORY_CREATED = "Category created successfully."
SUCCESS_CATEGORY_UPDATED = "Category updated successfully!"
SUCCESS_CATEGORY_DELETED = "Category deleted successfully."
SUCCESS_ORDER_CREATED = "Order created successfully! You can now add items."
SUCCESS_ORDER_UPDATED = "Order updated successfully!"
SUCCESS_ORDER_DELETED = "Order deleted successfully."
SUCCESS_ORDER_FINALIZED = "Order finalized successfully!"
SUCCESS_ITEM_ADDED_TO_ORDER = "Item added to order successfully."
SUCCESS_ITEM_REMOVED_FROM_ORDER = "Item removed from order successfully!"
SUCCESS_CONTACT_CREATED = "Contact added successfully."
SUCCESS_CONTACT_UPDATED = "Contact updated successfully!"
SUCCESS_CONTACT_DELETED = "Contact deleted successfully."
SUCCESS_COUNTRY_CREATED = 'Country "{name}" added successfully!'
SUCCESS_COUNTRY_UPDATED = 'Country "{name}" updated successfully!'
SUCCESS_COUNTRY_DELETED = 'Country "{name}" deleted successfully!'

# Query Optimization
BOOTH_DETAIL_PREFETCH = ['items__categories', 'items__images', 'contacts', 'images', 'videos']
ITEM_DETAIL_PREFETCH = ['categories', 'images']
ORDER_DETAIL_PREFETCH = ['items__item__booth', 'items__item__images']
MARKETPLACE_PREFETCH = ['booth', 'booth__user', 'booth__country', 'categories', 'images']

