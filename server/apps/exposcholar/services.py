#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Services module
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
Business logic services for the ExpoScholar application.
This layer handles complex operations and keeps views thin.
"""
from decimal import Decimal
from typing import List, Optional, Tuple

from django.db import transaction
from django.db.models import Max, Q, Sum, F

from .models import (Booth, BoothImage, BoothVideo, Category, Contact, Item,
                     ItemImage, Order, OrderItem, ShippingRate)
from .utils import sanitize_item_decimal_fields, sanitize_order_decimal_fields


class BoothService:
    """Service for booth-related operations."""
    
    @staticmethod
    def create_booth(user, booth_data, images=None, videos=None):
        """
        Create a new booth with images and videos.
        
        Args:
            user: User creating the booth
            booth_data: Dictionary of booth field values
            images: List of image files
            videos: List of video files
        
        Returns:
            Created Booth instance
        """
        with transaction.atomic():
            booth = Booth.objects.create(user=user, **booth_data)
            
            # Add images
            if images:
                for i, image in enumerate(images):
                    BoothImage.objects.create(
                        booth=booth,
                        image=image,
                        order=i,
                        is_primary=(i == 0)
                    )
            
            # Add videos
            if videos:
                for i, video in enumerate(videos):
                    BoothVideo.objects.create(
                        booth=booth,
                        video=video,
                        order=i,
                        is_primary=(i == 0)
                    )
            
            return booth
    
    @staticmethod
    def update_booth(booth, booth_data, new_images=None, new_videos=None,
                    removed_image_ids=None, removed_video_ids=None,
                    primary_image_id=None, primary_video_id=None):
        """
        Update booth with new data, images, and videos.
        
        Args:
            booth: Booth instance to update
            booth_data: Dictionary of updated field values
            new_images: List of new image files
            new_videos: List of new video files
            removed_image_ids: List of image IDs to remove
            removed_video_ids: List of video IDs to remove
            primary_image_id: ID of image to set as primary
            primary_video_id: ID of video to set as primary
        
        Returns:
            Updated Booth instance
        """
        with transaction.atomic():
            # Update booth fields
            for field, value in booth_data.items():
                setattr(booth, field, value)
            booth.save()
            
            # Remove images
            if removed_image_ids:
                BoothImage.objects.filter(id__in=removed_image_ids, booth=booth).delete()
            
            # Remove videos
            if removed_video_ids:
                BoothVideo.objects.filter(id__in=removed_video_ids, booth=booth).delete()
            
            # Set primary image
            if primary_image_id and not str(primary_image_id).startswith('new_'):
                BoothImage.objects.filter(booth=booth).update(is_primary=False)
                BoothImage.objects.filter(id=primary_image_id, booth=booth).update(is_primary=True)
            
            # Set primary video
            if primary_video_id and not str(primary_video_id).startswith('new_'):
                BoothVideo.objects.filter(booth=booth).update(is_primary=False)
                BoothVideo.objects.filter(id=primary_video_id, booth=booth).update(is_primary=True)
            
            # Add new images
            if new_images:
                max_order = booth.images.aggregate(max_order=Max('order'))['max_order'] or -1
                for i, image in enumerate(new_images):
                    is_primary = (i == 0 and not booth.images.filter(is_primary=True).exists())
                    BoothImage.objects.create(
                        booth=booth,
                        image=image,
                        order=max_order + i + 1,
                        is_primary=is_primary
                    )
            
            # Add new videos
            if new_videos:
                max_order = booth.videos.aggregate(max_order=Max('order'))['max_order'] or -1
                for i, video in enumerate(new_videos):
                    is_primary = (i == 0 and not booth.videos.filter(is_primary=True).exists())
                    BoothVideo.objects.create(
                        booth=booth,
                        video=video,
                        order=max_order + i + 1,
                        is_primary=is_primary
                    )
            
            return booth


class ItemService:
    """Service for item-related operations."""
    
    @staticmethod
    def create_item(booth, item_data, categories=None, images=None):
        """
        Create a new item with categories and images.
        
        Args:
            booth: Booth to which the item belongs
            item_data: Dictionary of item field values
            categories: List of Category instances
            images: List of image files
        
        Returns:
            Created Item instance
        """
        with transaction.atomic():
            item = Item.objects.create(booth=booth, **item_data)
            
            # Add categories
            if categories:
                item.categories.set(categories)
            
            # Add images
            if images:
                for i, image in enumerate(images):
                    ItemImage.objects.create(
                        item=item,
                        image=image,
                        order=i,
                        is_primary=(i == 0)
                    )
            
            return item
    
    @staticmethod
    def update_item(item, item_data, categories=None, new_images=None,
                   removed_image_ids=None, primary_image_id=None):
        """
        Update item with new data, categories, and images.
        
        Args:
            item: Item instance to update
            item_data: Dictionary of updated field values
            categories: List of Category instances
            new_images: List of new image files
            removed_image_ids: List of image IDs to remove
            primary_image_id: ID of image to set as primary
        
        Returns:
            Updated Item instance
        """
        with transaction.atomic():
            # Update item fields
            for field, value in item_data.items():
                setattr(item, field, value)
            item.save()
            
            # Update categories (allow clearing)
            if categories is not None:
                item.categories.set(categories)
            
            # Remove images
            if removed_image_ids:
                ItemImage.objects.filter(id__in=removed_image_ids, item=item).delete()
            
            # Set primary image
            if primary_image_id and not str(primary_image_id).startswith('new_'):
                ItemImage.objects.filter(item=item).update(is_primary=False)
                ItemImage.objects.filter(id=primary_image_id, item=item).update(is_primary=True)
            
            # Add new images
            if new_images:
                max_order = item.images.aggregate(max_order=Max('order'))['max_order'] or -1
                for i, image in enumerate(new_images):
                    is_primary = (i == 0 and not item.images.filter(is_primary=True).exists())
                    ItemImage.objects.create(
                        item=item,
                        image=image,
                        order=max_order + i + 1,
                        is_primary=is_primary
                    )
            
            return item
    
    @staticmethod
    def can_edit_item(item) -> Tuple[bool, Optional[List[Order]]]:
        """
        Check if an item can be edited.
        
        Args:
            item: Item instance
        
        Returns:
            Tuple of (can_edit: bool, orders_using_item: List[Order] or None)
        """
        try:
            orders_using = Order.objects.filter(items__item=item).distinct()
            can_edit = not orders_using.exists()
            return can_edit, list(orders_using) if not can_edit else None
        except Exception:
            # If there's any error, assume it can be edited
            return True, None
    
    @staticmethod
    def remove_item_from_orders(item):
        """
        Remove an item from all orders.
        
        Args:
            item: Item instance
        
        Returns:
            Number of orders affected
        """
        with transaction.atomic():
            orders = Order.objects.filter(items__item=item).distinct()
            count = orders.count()
            
            # Delete all OrderItems for this item
            OrderItem.objects.filter(item=item).delete()
            
            # Recalculate totals for affected orders
            for order in orders:
                order.calculate_totals()
            
            return count


class OrderService:
    """Service for order-related operations."""
    
    @staticmethod
    def calculate_order_totals(order):
        """
        Calculate subtotal, shipping cost, and total cost for an order.
        
        Args:
            order: Order instance
        
        Returns:
            Updated Order instance
        """
        order_items = order.items.select_related('item__booth').all()
        
        # Calculate subtotal
        try:
            order.subtotal = sum(
                item.total_price
                for item in order_items
            )
        except Exception:
            order.subtotal = Decimal(0)
        
        # Calculate shipping cost if container is specified
        if order.shipping_container and order.shipping_cost is None:
            total_volume = Decimal(0)
            for item in order_items:
                if item.item and item.item.package_volume:
                    try:
                        total_volume += item.item.package_volume * item.quantity
                    except Exception:
                        continue
            
            # Check if total volume fits in container
            if total_volume <= order.shipping_container.volume and order_items.exists():
                first_item = order_items.first()
                if first_item.item and first_item.item.booth and first_item.item.booth.country and order.origin_country:
                    try:
                        shipping_rate = ShippingRate.objects.get(
                            origin_country=first_item.item.booth.country,
                            destination_country=order.origin_country,
                            container_type=order.shipping_container,
                        )
                        order.shipping_cost = shipping_rate.cost
                    except ShippingRate.DoesNotExist:
                        pass
        
        # Calculate total cost
        try:
            shipping_cost = order.shipping_cost if order.shipping_cost is not None else Decimal(0)
            order.total_cost = order.subtotal + shipping_cost
        except Exception:
            order.total_cost = order.subtotal if order.subtotal is not None else Decimal(0)
        
        order.save()
        return order
    
    @staticmethod
    def calculate_total_volume(order) -> Decimal:
        """
        Calculate total volume of all items in an order.
        
        Args:
            order: Order instance
        
        Returns:
            Total volume in cubic meters
        """
        result = order.items.aggregate(
            total=Sum(F('quantity') * F('item__package_volume'))
        )
        return result['total'] or Decimal(0)
    
    @staticmethod
    def check_container_capacity(order) -> Tuple[bool, Optional[str]]:
        """
        Check if order items fit in the selected container.
        
        Args:
            order: Order instance
        
        Returns:
            Tuple of (fits: bool, error_message: str or None)
        """
        if not order.shipping_container:
            return True, None
        
        total_volume = OrderService.calculate_total_volume(order)
        container_capacity = order.shipping_container.volume
        
        if total_volume > container_capacity:
            return False, (
                f"Total item volume ({total_volume:.4f} m³) exceeds "
                f"container capacity ({container_capacity} m³)"
            )
        
        return True, None
    
    @staticmethod
    def add_item_to_order(order, item, package_quantity) -> Tuple[bool, str, Optional[OrderItem]]:
        """
        Add an item to an order.
        
        IMPORTANT: quantity parameter represents NUMBER OF PACKAGES/BOXES, not individual items.
        
        Args:
            order: Order instance
            item: Item instance
            package_quantity: Number of packages/boxes to add (NOT individual items)
        
        Returns:
            Tuple of (success: bool, message: str, order_item: OrderItem or None)
        """
        from .constants import SUCCESS_ITEM_ADDED_TO_ORDER
        
        # Calculate minimum package quantity
        items_per_box = item.pieces_per_box if item.pieces_per_box and item.pieces_per_box > 0 else 1
        min_package_quantity = (item.min_order_quantity + items_per_box - 1) // items_per_box
        
        # Validate minimum package quantity
        if package_quantity < min_package_quantity:
            return False, (
                f"Minimum package quantity is {min_package_quantity} packages. "
                f"Each package contains {items_per_box} items. "
                f"MOQ is {item.min_order_quantity} items = {min_package_quantity} packages minimum."
            ), None
        
        with transaction.atomic():
            # Check if item already exists in order
            order_item, created = OrderItem.objects.get_or_create(
                order=order,
                item=item,
                defaults={'quantity': package_quantity, 'unit_price': item.unit_price or Decimal(0)}
            )
            
            if not created:
                # Add to existing package quantity
                order_item.quantity += package_quantity
                order_item.save()
            
            # Recalculate totals
            OrderService.calculate_order_totals(order)
            
            # Check capacity
            fits, error = OrderService.check_container_capacity(order)
            if not fits:
                # Rollback by removing the added package quantity
                if created:
                    order_item.delete()
                else:
                    order_item.quantity -= package_quantity
                    if order_item.quantity <= 0:
                        order_item.delete()
                    else:
                        order_item.save()
                OrderService.calculate_order_totals(order)
                return False, error, None
            
            # Calculate total items for the message
            total_items = package_quantity * items_per_box
            return True, SUCCESS_ITEM_ADDED_TO_ORDER, order_item
    
    @staticmethod
    def remove_item_from_order(order, order_item_id) -> Tuple[bool, str]:
        """
        Remove an item from an order.
        
        Args:
            order: Order instance
            order_item_id: OrderItem ID to remove
        
        Returns:
            Tuple of (success: bool, message: str)
        """
        from .constants import SUCCESS_ITEM_REMOVED_FROM_ORDER
        
        try:
            with transaction.atomic():
                order_item = OrderItem.objects.get(id=order_item_id, order=order)
                order_item.delete()
                OrderService.calculate_order_totals(order)
                return True, SUCCESS_ITEM_REMOVED_FROM_ORDER
        except OrderItem.DoesNotExist:
            return False, "Order item not found"


class CategoryService:
    """Service for category-related operations."""
    
    @staticmethod
    def get_or_create_categories(user, category_names: List[str]) -> List[Category]:
        """
        Get or create categories by name for a user.
        
        Args:
            user: User who owns the categories
            category_names: List of category names
        
        Returns:
            List of Category instances
        """
        categories = []
        for name in category_names:
            name = name.strip()
            if name:
                category, _ = Category.objects.get_or_create(
                    user=user,
                    name=name,
                    defaults={'description': ''}
                )
                categories.append(category)
        return categories

