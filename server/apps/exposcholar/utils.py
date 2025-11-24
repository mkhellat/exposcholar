#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Utils module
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
Utility functions for the ExpoScholar application.
"""
from decimal import Decimal, InvalidOperation
from typing import List, Optional

from .constants import (ITEM_DECIMAL_FIELDS, ORDER_DECIMAL_FIELDS,
                        ORDER_ITEM_DECIMAL_FIELDS)


def sanitize_decimal_fields(obj, field_names: Optional[List[str]] = None):
    """
    Fix invalid decimal fields on a model instance by setting them to 0.00.
    
    Args:
        obj: The model instance to sanitize
        field_names: List of field names to check. If None, uses default based on model type.
    
    Returns:
        The sanitized object
    """
    if field_names is None:
        # Determine field names based on model type
        from .models import Item, Order, OrderItem
        
        if isinstance(obj, Item):
            field_names = ITEM_DECIMAL_FIELDS
        elif isinstance(obj, Order):
            field_names = ORDER_DECIMAL_FIELDS
        elif isinstance(obj, OrderItem):
            field_names = ORDER_ITEM_DECIMAL_FIELDS
        else:
            # For unknown types, don't sanitize anything
            return obj
    
    changed = False
    for field_name in field_names:
        try:
            # Try to access the field value
            value = getattr(obj, field_name, None)
            if value is not None:
                # Try to convert to Decimal to trigger any conversion errors
                _ = Decimal(str(value))
        except (InvalidOperation, TypeError, ValueError):
            # If there's an error, set to 0.00
            setattr(obj, field_name, Decimal('0.00'))
            changed = True
    
    if changed:
        obj.save()
    
    return obj


def sanitize_item_decimal_fields(item):
    """
    Specifically sanitize Item model decimal fields.
    
    Args:
        item: Item instance
    
    Returns:
        Sanitized item
    """
    return sanitize_decimal_fields(item, ITEM_DECIMAL_FIELDS)


def sanitize_order_decimal_fields(order):
    """
    Specifically sanitize Order model decimal fields.
    
    Args:
        order: Order instance
    
    Returns:
        Sanitized order
    """
    return sanitize_decimal_fields(order, ORDER_DECIMAL_FIELDS)


def calculate_min_package_quantity(item):
    """
    Calculate minimum package quantity for an item.
    Formula: MOQ ÷ Items Per Box (rounded up)
    
    Args:
        item: Item instance
    
    Returns:
        Minimum package quantity (int)
    """
    if item.pieces_per_box and item.pieces_per_box > 0:
        import math
        return math.ceil(item.min_order_quantity / item.pieces_per_box)
    return item.min_order_quantity


def format_file_size(size_bytes: int) -> str:
    """
    Format file size in bytes to human-readable format.
    
    Args:
        size_bytes: Size in bytes
    
    Returns:
        Formatted size string (e.g., "5.2 MB")
    """
    if size_bytes is None:
        return "Unknown"
    
    for unit in ['B', 'KB', 'MB', 'GB']:
        if size_bytes < 1024.0:
            return f"{size_bytes:.2f} {unit}"
        size_bytes /= 1024.0
    return f"{size_bytes:.2f} TB"


def format_duration(duration) -> str:
    """
    Format duration to HH:MM:SS or MM:SS format.
    
    Args:
        duration: timedelta object
    
    Returns:
        Formatted duration string
    """
    if not duration:
        return "00:00"
    
    total_seconds = int(duration.total_seconds())
    hours = total_seconds // 3600
    minutes = (total_seconds % 3600) // 60
    seconds = total_seconds % 60
    
    if hours > 0:
        return f"{hours:02d}:{minutes:02d}:{seconds:02d}"
    else:
        return f"{minutes:02d}:{seconds:02d}"


def validate_image_file(file):
    """
    Validate image file type and size.
    
    Args:
        file: Uploaded file object
    
    Returns:
        tuple: (is_valid, error_message)
    """
    from .constants import ALLOWED_IMAGE_TYPES, MAX_IMAGE_SIZE_BYTES, ERROR_IMAGE_TOO_LARGE, ERROR_INVALID_FILE_TYPE
    
    # Check file size (reasonable limit to prevent DoS)
    if MAX_IMAGE_SIZE_BYTES and file.size > MAX_IMAGE_SIZE_BYTES:
        return False, ERROR_IMAGE_TOO_LARGE.format(size=MAX_IMAGE_SIZE_BYTES // (1024 * 1024))
    
    # Check file type
    if file.content_type not in ALLOWED_IMAGE_TYPES:
        return False, ERROR_INVALID_FILE_TYPE.format(types=", ".join(ALLOWED_IMAGE_TYPES))
    
    return True, None


def validate_video_file(file):
    """
    Validate video file type and size.
    
    Args:
        file: Uploaded file object
    
    Returns:
        tuple: (is_valid, error_message)
    """
    from .constants import ALLOWED_VIDEO_TYPES, MAX_VIDEO_SIZE_BYTES, ERROR_INVALID_FILE_TYPE
    
    # Check file size (reasonable limit to prevent DoS)
    if MAX_VIDEO_SIZE_BYTES and file.size > MAX_VIDEO_SIZE_BYTES:
        return False, f"Video size cannot exceed {MAX_VIDEO_SIZE_BYTES // (1024 * 1024)}MB"
    
    # Check file type
    if file.content_type not in ALLOWED_VIDEO_TYPES:
        return False, ERROR_INVALID_FILE_TYPE.format(types=", ".join(ALLOWED_VIDEO_TYPES))
    
    return True, None


def get_optimized_queryset(model, filters=None, prefetch=None, select_related=None):
    """
    Get an optimized queryset with proper prefetch and select_related.
    
    Args:
        model: Django model class
        filters: Dictionary of filters to apply
        prefetch: List of relations to prefetch
        select_related: List of relations to select_related
    
    Returns:
        Optimized queryset
    """
    queryset = model.objects.all()
    
    if filters:
        queryset = queryset.filter(**filters)
    
    if select_related:
        queryset = queryset.select_related(*select_related)
    
    if prefetch:
        queryset = queryset.prefetch_related(*prefetch)
    
    return queryset

