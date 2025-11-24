#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Data models for exposcholar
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

import math
import decimal
from decimal import Decimal

from django.contrib.auth import get_user_model  # pyright: ignore[reportMissingImports]
from django.core.validators import MinValueValidator  # pyright: ignore[reportMissingImports]
from django.db import models  # pyright: ignore[reportMissingImports]
from django.db.models import Q  # pyright: ignore[reportMissingImports]
# from imagekit.models import ProcessedImageField
# from imagekit.processors import ResizeToFill
from django.db.models import ImageField  # pyright: ignore[reportMissingImports]
from django.utils import timezone  # pyright: ignore[reportMissingImports]

User = get_user_model()


class Country(models.Model):
    """Model for storing country information for shipping purposes."""

    name = models.CharField(max_length=100)
    code = models.CharField(max_length=2)
    flag_emoji = models.CharField(max_length=10, blank=True, help_text="Unicode flag emoji (e.g., 🇺🇸)")
    region = models.CharField(max_length=50, blank=True, help_text="Geographic region (e.g., Europe, Asia)")
    
    # User ownership - None means system country, User means user-created
    created_by = models.ForeignKey(
        User, 
        on_delete=models.CASCADE, 
        null=True, 
        blank=True,
        help_text="User who created this country (None for system countries)"
    )
    
    # Metadata
    is_active = models.BooleanField(default=True)
    is_system_country = models.BooleanField(default=False, help_text="True for countries from populate_countries command")
    created_at = models.DateTimeField(default=timezone.now)
    notes = models.TextField(blank=True, help_text="User notes about this country")

    class Meta:
        verbose_name_plural = "Countries"
        ordering = ["region", "name"]
        # Allow same name/code for different users, but unique per user
        # Separate constraints for user countries and system countries
        constraints = [
            # Unique constraint for user-created countries
            models.UniqueConstraint(
                fields=['name', 'created_by'],
                condition=Q(created_by__isnull=False),
                name='unique_country_name_per_user'
            ),
            models.UniqueConstraint(
                fields=['code', 'created_by'],
                condition=Q(created_by__isnull=False),
                name='unique_country_code_per_user'
            ),
            # Unique constraint for system countries (created_by is NULL)
            models.UniqueConstraint(
                fields=['name'],
                condition=Q(created_by__isnull=True),
                name='unique_system_country_name'
            ),
            models.UniqueConstraint(
                fields=['code'],
                condition=Q(created_by__isnull=True),
                name='unique_system_country_code'
            ),
        ]
        indexes = [
            models.Index(fields=['created_by', 'name']),
            models.Index(fields=['is_system_country', 'is_active']),
            models.Index(fields=['region']),
        ]

    def __str__(self):
        owner = f" ({self.created_by.email})" if self.created_by else " (System)"
        return f"{self.name}{owner}"

    @property
    def is_user_created(self):
        """Check if this country was created by a user (not system)"""
        return self.created_by is not None

    def can_edit(self, user):
        """Check if user can edit this country"""
        if user.is_superuser or user.is_staff:
            return True
        return self.created_by == user

    def can_delete(self, user):
        """Check if user can delete this country"""
        if user.is_superuser or user.is_staff:
            return True
        return self.created_by == user


class ContainerType(models.Model):
    """Model for storing shipping container types."""

    name = models.CharField(max_length=100)
    description = models.TextField(blank=True)
    volume = models.DecimalField(
        max_digits=10, 
        decimal_places=2, 
        help_text="Volume in cubic meters",
        validators=[MinValueValidator(Decimal('0.01'))]
    )

    class Meta:
        indexes = [
            models.Index(fields=['volume']),
        ]

    def __str__(self):
        return f"{self.name} ({self.volume}m³)"


class ShippingRate(models.Model):
    """
    Model for storing shipping rates between countries for different container types.
    """

    origin_country = models.ForeignKey(
        Country, on_delete=models.CASCADE, related_name="shipping_origins"
    )
    destination_country = models.ForeignKey(
        Country, on_delete=models.CASCADE, related_name="shipping_destinations"
    )
    container_type = models.ForeignKey(ContainerType, on_delete=models.CASCADE)
    cost = models.DecimalField(
        max_digits=10, 
        decimal_places=2,
        validators=[MinValueValidator(Decimal('0.00'))]
    )

    class Meta:
        unique_together = ["origin_country", "destination_country", "container_type"]
        indexes = [
            models.Index(fields=['origin_country', 'destination_country']),
            models.Index(fields=['container_type']),
        ]

    def __str__(self):
        return f"{self.origin_country} to {self.destination_country} - {self.container_type}"


class Booth(models.Model):
    """
    Model for storing exhibition booth/stand information.
    Each booth can have multiple associated items.
    """

    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name="booths")
    created_at = models.DateTimeField(default=timezone.now)
    last_modified = models.DateTimeField(default=timezone.now)
    title = models.CharField(max_length=255, blank=True)
    notes = models.TextField(blank=True)

    # Address Information
    address = models.TextField(blank=True)
    city = models.CharField(max_length=100, blank=True)
    state = models.CharField(max_length=100, blank=True)
    postal_code = models.CharField(max_length=20, blank=True)
    country = models.CharField(max_length=100, blank=True, null=True, default='', help_text="Country where this booth is located")

    # Booth Address
    booth_number = models.CharField(max_length=50, blank=True)
    hall = models.CharField(max_length=100, blank=True)
    event_name = models.CharField(max_length=255, blank=True)
    event_date = models.DateField(null=True, blank=True)

    # Contact Information
    website = models.URLField(max_length=255, blank=True)
    phone = models.CharField(max_length=50, blank=True)

    class Meta:
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=['user', '-created_at']),
            models.Index(fields=['event_name']),
            models.Index(fields=['country']),
        ]

    @property
    def primary_image(self):
        """Get the primary image, or the first image if no primary is set"""
        primary = self.images.filter(is_primary=True).first()
        if primary:
            return primary
        return self.images.first()

    @property
    def primary_video(self):
        """Get the primary video, or the first video if no primary is set"""
        primary = self.videos.filter(is_primary=True).first()
        if primary:
            return primary
        return self.videos.first()

    def save(self, *args, **kwargs):
        # Update last_modified when saving
        self.last_modified = timezone.now()
        super().save(*args, **kwargs)

    def __str__(self):
        return f"Booth {self.id}" if not self.title else self.title


class Contact(models.Model):
    """
    Model for storing contact persons associated with booths.
    """

    booth = models.ForeignKey(Booth, on_delete=models.CASCADE, related_name="contacts")
    first_name = models.CharField(max_length=100)
    last_name = models.CharField(max_length=100)
    email = models.EmailField()
    phone = models.CharField(max_length=50, blank=True)
    position = models.CharField(max_length=100, blank=True)
    is_primary = models.BooleanField(default=False)
    created_at = models.DateTimeField(default=timezone.now)
    notes = models.TextField(blank=True)

    class Meta:
        ordering = ["-is_primary", "first_name", "last_name"]

    def __str__(self):
        return f"{self.first_name} {self.last_name}"

    def save(self, *args, **kwargs):
        # If this contact is marked as primary, unset is_primary for other contacts
        if self.is_primary:
            Contact.objects.filter(booth=self.booth).exclude(id=self.id).update(
                is_primary=False
            )
        super().save(*args, **kwargs)


class Category(models.Model):
    """
    Model for storing user-specific item categories.
    Each user can create their own categories to organize items.
    """

    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name="categories")
    name = models.CharField(max_length=100)
    description = models.TextField(blank=True, null=True)
    created_at = models.DateTimeField(default=timezone.now)

    class Meta:
        verbose_name_plural = "Categories"
        ordering = ["name"]
        constraints = [
            models.UniqueConstraint(
                fields=["user", "name"], name="unique_category_per_user"
            )
        ]
        indexes = [
            models.Index(fields=['user', 'name']),
        ]

    def __str__(self):
        return self.name


class BoothImage(models.Model):
    """
    Model for storing multiple images for each booth.
    """

    booth = models.ForeignKey("Booth", on_delete=models.CASCADE, related_name="images")
    image = ImageField(
        upload_to="booth_images/",
        null=False,
        blank=False,
    )
    created_at = models.DateTimeField(default=timezone.now)
    order = models.PositiveIntegerField(default=0, help_text="Order of the image")
    is_primary = models.BooleanField(
        default=False, help_text="Whether this is the primary image"
    )

    class Meta:
        ordering = ["order", "created_at"]

    def __str__(self):
        return f"Image {self.id} for Booth {self.booth.id}"

    def save(self, *args, **kwargs):
        # If this image is being set as primary, unset all other primary images for this booth
        if self.is_primary:
            BoothImage.objects.filter(booth=self.booth, is_primary=True).exclude(
                id=self.id
            ).update(is_primary=False)
        super().save(*args, **kwargs)


class BoothVideo(models.Model):
    """
    Model for storing videos for each booth.
    """

    booth = models.ForeignKey("Booth", on_delete=models.CASCADE, related_name="videos")
    video = models.FileField(
        upload_to="booth_videos/",
        null=False,
        blank=False,
        help_text="Upload a video file (MP4, MOV, AVI, etc.)",
    )
    title = models.CharField(
        max_length=200, blank=True, help_text="Optional title for the video"
    )
    description = models.TextField(
        blank=True, help_text="Optional description of the video"
    )
    thumbnail = ImageField(
        upload_to="booth_video_thumbnails/",
        null=True,
        blank=True,
        help_text="Optional thumbnail image for the video",
    )
    duration = models.DurationField(null=True, blank=True, help_text="Video duration")
    file_size = models.PositiveIntegerField(
        null=True, blank=True, help_text="File size in bytes"
    )
    created_at = models.DateTimeField(default=timezone.now)
    order = models.PositiveIntegerField(default=0, help_text="Order of the video")
    is_primary = models.BooleanField(
        default=False, help_text="Whether this is the primary video"
    )

    class Meta:
        ordering = ["order", "created_at"]

    def __str__(self):
        return f"Video {self.id} for Booth {self.booth.id}"

    def save(self, *args, **kwargs):
        # If this video is being set as primary, unset all other primary videos for this booth
        if self.is_primary:
            BoothVideo.objects.filter(booth=self.booth, is_primary=True).exclude(
                id=self.id
            ).update(is_primary=False)
        super().save(*args, **kwargs)

    @property
    def file_size_mb(self):
        """Return file size in MB"""
        if self.file_size:
            return round(self.file_size / (1024 * 1024), 2)
        return None

    @property
    def duration_formatted(self):
        """Return formatted duration string"""
        if self.duration:
            total_seconds = int(self.duration.total_seconds())
            hours = total_seconds // 3600
            minutes = (total_seconds % 3600) // 60
            seconds = total_seconds % 60

            if hours > 0:
                return f"{hours:02d}:{minutes:02d}:{seconds:02d}"
            else:
                return f"{minutes:02d}:{seconds:02d}"
        return None


class ItemImage(models.Model):
    """
    Model for storing multiple images for each item.
    """

    item = models.ForeignKey("Item", on_delete=models.CASCADE, related_name="images")
    image = ImageField(
        upload_to="item_images/",
        null=False,
        blank=False,
    )
    created_at = models.DateTimeField(default=timezone.now)
    order = models.PositiveIntegerField(default=0, help_text="Order of the image")
    is_primary = models.BooleanField(
        default=False, help_text="Whether this is the primary image"
    )

    class Meta:
        ordering = ["order", "created_at"]

    def __str__(self):
        return f"Image {self.id} for Item {self.item.id}"

    def save(self, *args, **kwargs):
        # If this image is being set as primary, unset all other primary images for this item
        if self.is_primary:
            ItemImage.objects.filter(item=self.item, is_primary=True).exclude(
                id=self.id
            ).update(is_primary=False)
        super().save(*args, **kwargs)


class Item(models.Model):
    """
    Model for storing items displayed at exhibition booths.
    Each item belongs to a specific booth.
    """

    booth = models.ForeignKey(Booth, on_delete=models.CASCADE, related_name="items")
    categories = models.ManyToManyField(Category, blank=True, related_name="items")
    created_at = models.DateTimeField(default=timezone.now)
    last_modified = models.DateTimeField(default=timezone.now)
    title = models.CharField(max_length=255, blank=True)
    unit_price = models.DecimalField(
        max_digits=10,
        decimal_places=2,
        default=1,
        help_text="Price per unit",
        null=True,
        blank=True,
        validators=[MinValueValidator(Decimal('0.00'))]
    )
    length = models.DecimalField(
        max_digits=8, 
        decimal_places=2, 
        help_text="Length in cm", 
        null=True, 
        blank=True,
        validators=[MinValueValidator(Decimal('0.01'))]
    )
    width = models.DecimalField(
        max_digits=8, 
        decimal_places=2, 
        help_text="Width in cm", 
        null=True, 
        blank=True,
        validators=[MinValueValidator(Decimal('0.01'))]
    )
    height = models.DecimalField(
        max_digits=8, 
        decimal_places=2, 
        help_text="Height in cm", 
        null=True, 
        blank=True,
        validators=[MinValueValidator(Decimal('0.01'))]
    )
    volume = models.DecimalField(
        max_digits=10, 
        decimal_places=4, 
        help_text="Volume in m³", 
        null=True, 
        blank=True,
        validators=[MinValueValidator(Decimal('0.0001'))]
    )
    package_volume = models.DecimalField(
        max_digits=10,
        decimal_places=4,
        help_text="Package volume in m³",
        null=True,
        blank=True,
        validators=[MinValueValidator(Decimal('0.0001'))]
    )
    pieces_per_box = models.PositiveIntegerField(
        null=True,
        blank=True,
        help_text="Number of pieces per box (optional)",
        validators=[MinValueValidator(1)]
    )
    weight = models.DecimalField(
        max_digits=8, 
        decimal_places=2, 
        help_text="Weight in kg", 
        null=True, 
        blank=True,
        validators=[MinValueValidator(Decimal('0.01'))]
    )
    min_order_quantity = models.PositiveIntegerField(
        default=1, 
        help_text="Minimum order quantity",
        validators=[MinValueValidator(1)]
    )
    description = models.TextField(blank=True)
    notes = models.TextField(blank=True)
    price = models.CharField(max_length=100, blank=True)
    
    # Availability fields
    AVAILABILITY_CHOICES = [
        ('ready_to_ship', 'Ready to Ship'),
        ('made_to_order', 'Made-to-Order'),
    ]
    availability_status = models.CharField(
        max_length=20,
        choices=AVAILABILITY_CHOICES,
        default='ready_to_ship',
        help_text="Item availability status"
    )
    lead_time_days = models.PositiveIntegerField(
        null=True,
        blank=True,
        help_text="Lead time in days (for Made-to-Order items)",
        validators=[MinValueValidator(1)]
    )

    class Meta:
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=['booth', '-created_at']),
            models.Index(fields=['unit_price']),
            models.Index(fields=['package_volume']),
        ]

    def __str__(self):
        return f"Item {self.id}" if not self.title else self.title

    @property
    def primary_image(self):
        """Get the primary image, or the first image if no primary is set"""
        primary = self.images.filter(is_primary=True).first()
        if primary:
            return primary
        return self.images.first()

    @property
    def is_used_in_orders(self):
        """Check if this item is being used in any orders"""
        return OrderItem.objects.filter(item=self).exists()

    @property
    def orders_using_item(self):
        """Get all orders that contain this item"""
        return Order.objects.filter(items__item=self).distinct()

    def can_be_edited(self):
        """Check if this item can be edited (not used in any orders)"""
        return not self.is_used_in_orders

    def get_min_package_quantity(self):
        """
        Calculate minimum package quantity: MOQ ÷ Items Per Box (rounded up)
        
        Returns:
            int: Minimum number of packages required to meet MOQ
        """
        if self.pieces_per_box and self.pieces_per_box > 0:
            import math
            return math.ceil(self.min_order_quantity / self.pieces_per_box)
        return self.min_order_quantity
    
    @property
    def min_package_quantity(self):
        """
        Property alias for get_min_package_quantity() for easier template usage.
        
        Usage in templates:
            {{ item.min_package_quantity }}
        
        Returns:
            int: Minimum number of packages required
        """
        return self.get_min_package_quantity()
    
    @property
    def availability_display(self):
        """
        Get a user-friendly display of item availability.
        
        Returns:
            str: Formatted availability string
        """
        if self.availability_status == 'ready_to_ship':
            return "Ready to Ship"
        elif self.availability_status == 'made_to_order' and self.lead_time_days:
            return f"Made-to-Order ({self.lead_time_days} days)"
        elif self.availability_status == 'made_to_order':
            return "Made-to-Order"
        return "Unknown"

    def save(self, *args, **kwargs):
        # Update last_modified when saving
        self.last_modified = timezone.now()

        if self.length and self.width and self.height and not self.volume:
            volume_cm3 = self.length * self.width * self.height
            self.volume = Decimal(volume_cm3) / Decimal("1000000.0")
        super().save(*args, **kwargs)


class Order(models.Model):
    """
    Model for storing customer orders.
    """

    STATUS_CHOICES = [
        ("open", "Open"),
        ("finalized", "Finalized"),
    ]

    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name="orders")
    created_at = models.DateTimeField(default=timezone.now)
    updated_at = models.DateTimeField(auto_now=True)
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default="open")

    event_name = models.CharField(
        max_length=255, 
        help_text="Event name where items will be shipping from",
        blank=True,  # Temporarily allow blanks for migration
        null=True,   # Temporarily allow nulls for migration
        default=None
    )
    origin_country = models.ForeignKey(
        Country, 
        on_delete=models.SET_NULL, 
        null=True, 
        blank=True,  # Make it optional
        help_text="Country where items will be shipped from",
        related_name="orders_origin"
    )
    shipping_container = models.ForeignKey(
        ContainerType, on_delete=models.PROTECT, null=True, blank=True
    )
    shipping_cost = models.DecimalField(
        max_digits=10, decimal_places=2, null=True, blank=True
    )

    order_notes = models.TextField(blank=True)

    subtotal = models.DecimalField(
        max_digits=10, 
        decimal_places=2, 
        default=0,
        validators=[MinValueValidator(Decimal('0.00'))]
    )
    total_cost = models.DecimalField(
        max_digits=10, 
        decimal_places=2, 
        default=0,
        validators=[MinValueValidator(Decimal('0.00'))]
    )

    class Meta:
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=['user', '-created_at']),
            models.Index(fields=['status']),
            models.Index(fields=['event_name']),
            models.Index(fields=['origin_country']),
        ]

    def __str__(self):
        return f"Order #{self.id} by {self.user.get_full_name()}"

    def calculate_totals(self):
        """Calculate subtotal, shipping cost, and total cost for the order"""
        order_items = self.items.all()
        
        # Calculate subtotal with error handling
        try:
            self.subtotal = sum(item.total_price for item in order_items)
        except (decimal.InvalidOperation, TypeError, ValueError):
            self.subtotal = Decimal(0)

        if self.shipping_container:
            total_volume = Decimal(0)
            for item in order_items:
                if item.item and item.item.package_volume is not None:
                    try:
                        total_volume += item.item.package_volume * item.quantity
                    except (decimal.InvalidOperation, TypeError, ValueError):
                        # Skip items with invalid volume data
                        continue

            if total_volume <= self.shipping_container.volume:
                if order_items.exists():
                    first_item = order_items.first()
                    if first_item.item and first_item.item.booth and first_item.item.booth.country:
                        try:
                            shipping_rate = ShippingRate.objects.get(
                                origin_country=first_item.item.booth.country,
                                destination_country=self.origin_country,  # Use new origin_country field
                                container_type=self.shipping_container,
                            )
                            # Only set shipping_cost if not already manually provided
                            if self.shipping_cost is None:
                                self.shipping_cost = shipping_rate.cost
                        except ShippingRate.DoesNotExist:
                            pass

        # Calculate total cost with error handling
        try:
            shipping_cost = self.shipping_cost if self.shipping_cost is not None else Decimal(0)
            self.total_cost = self.subtotal + shipping_cost
        except (decimal.InvalidOperation, TypeError, ValueError):
            self.total_cost = self.subtotal if self.subtotal is not None else Decimal(0)
            
        self.save()


class OrderItem(models.Model):
    """
    Model for storing individual items within an order.
    """

    order = models.ForeignKey(Order, on_delete=models.CASCADE, related_name="items")
    item = models.ForeignKey(Item, on_delete=models.PROTECT)
    quantity = models.PositiveIntegerField(
        default=1,
        validators=[MinValueValidator(1)]
    )
    unit_price = models.DecimalField(
        max_digits=10, 
        decimal_places=2, 
        help_text="Price per unit at time of order",
        validators=[MinValueValidator(Decimal('0.00'))]
    )

    class Meta:
        indexes = [
            models.Index(fields=['order', 'item']),
        ]

    def __str__(self):
        """
        Display format: "20 packages (100 items) x Item Name"
        """
        total_items = self.total_items_count
        if total_items > self.quantity:
            return f"{self.quantity} packages ({total_items} items) x {self.item.title}"
        return f"{self.quantity} x {self.item.title}"

    @property
    def total_items_count(self):
        """
        Calculate total number of individual items (not packages).
        
        Formula: package_quantity × pieces_per_box
        
        Returns:
            int: Total number of individual items
        """
        if not self.item.pieces_per_box or self.item.pieces_per_box <= 0:
            return self.quantity  # If no pieces_per_box, assume 1:1
        return self.quantity * self.item.pieces_per_box

    @property
    def total_price(self):
        """
        Calculate total price for this order item.
        
        Formula: unit_price × packages × items_per_package
        """
        try:
            pieces_per_box = self.item.pieces_per_box or 1
            return self.unit_price * self.quantity * pieces_per_box
        except (decimal.InvalidOperation, TypeError, ValueError, AttributeError):
            return Decimal(0)

    @property
    def calculated_total_volume(self):
        """
        Calculates the total volume for this order item.
        
        IMPORTANT: 'quantity' field represents NUMBER OF PACKAGES/BOXES, not individual items.
        
        Formula: package_quantity × package_volume (CBM)
        
        Example:
            - quantity = 20 packages
            - item.package_volume = 0.5 CBM per package
            - Total volume = 20 × 0.5 = 10 CBM
        
        Returns:
            Decimal: Total volume in cubic meters (CBM)
        """
        if self.item.package_volume is None:
            return Decimal(0)

        try:
            # Calculate total volume: package quantity × package volume (CBM)
            total_volume = Decimal(self.quantity) * self.item.package_volume
            return total_volume
        except (decimal.InvalidOperation, TypeError, ValueError):
            # Handle any decimal operation errors gracefully
            return Decimal(0)
