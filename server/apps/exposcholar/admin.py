#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Django admin configuration for exposcholar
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

from django.contrib import admin  # pyright: ignore[reportMissingImports]

from .models import (Booth, ContainerType, Country, Item, ItemImage, Order, OrderItem,
                     ShippingRate)


@admin.register(Country)
class CountryAdmin(admin.ModelAdmin):
    list_display = ("name", "code", "flag_emoji", "region", "created_by", "is_system_country", "is_active", "created_at")
    list_filter = ("is_system_country", "is_active", "region", "created_by", "created_at")
    search_fields = ("name", "code", "region", "notes")
    list_editable = ("is_active",)
    readonly_fields = ("created_at",)
    list_per_page = 50
    date_hierarchy = 'created_at'
    
    fieldsets = (
        (None, {
            'fields': ('name', 'code', 'flag_emoji', 'region')
        }),
        ('Ownership', {
            'fields': ('created_by', 'is_system_country'),
            'classes': ('collapse',)
        }),
        ('Status', {
            'fields': ('is_active', 'created_at'),
            'classes': ('collapse',)
        }),
        ('Notes', {
            'fields': ('notes',),
            'classes': ('collapse',)
        }),
    )
    
    actions = ['mark_as_active', 'mark_as_inactive']
    
    def get_queryset(self, request):
        """Show all countries to admins with optimized queries"""
        return super().get_queryset(request).select_related('created_by')
    
    def save_model(self, request, obj, form, change):
        """Set created_by if not set"""
        if not obj.created_by and not change:
            obj.created_by = request.user
        super().save_model(request, obj, form, change)
    
    def mark_as_active(self, request, queryset):
        """Mark selected countries as active"""
        updated = queryset.update(is_active=True)
        self.message_user(request, f"{updated} countries marked as active.")
    mark_as_active.short_description = "Mark selected countries as active"
    
    def mark_as_inactive(self, request, queryset):
        """Mark selected countries as inactive"""
        updated = queryset.update(is_active=False)
        self.message_user(request, f"{updated} countries marked as inactive.")
    mark_as_inactive.short_description = "Mark selected countries as inactive"


@admin.register(ContainerType)
class ContainerTypeAdmin(admin.ModelAdmin):
    list_display = ("name", "volume", "description")
    search_fields = ("name", "description")
    list_per_page = 25
    ordering = ('volume',)


@admin.register(ShippingRate)
class ShippingRateAdmin(admin.ModelAdmin):
    list_display = ("origin_country", "destination_country", "container_type", "cost")
    list_filter = ("origin_country", "destination_country", "container_type")
    search_fields = ("origin_country__name", "destination_country__name")
    list_per_page = 50
    autocomplete_fields = ['origin_country', 'destination_country', 'container_type']
    
    def get_queryset(self, request):
        """Optimize queries with select_related"""
        return super().get_queryset(request).select_related(
            'origin_country', 'destination_country', 'container_type'
        )


class ItemInline(admin.TabularInline):
    model = Item
    extra = 0
    fields = (
        "title",
        "unit_price",
        "length",
        "width",
        "height",
        "volume",
        "min_order_quantity",
    )


class ItemImageInline(admin.TabularInline):
    model = ItemImage
    extra = 0
    fields = ("image", "is_primary", "order")


@admin.register(Booth)
class BoothAdmin(admin.ModelAdmin):
    list_display = ("title", "user", "country", "booth_number", "hall", "event_name", "created_at")
    list_filter = ("user", "country", "event_name", "created_at")
    search_fields = ("title", "user__email", "user__first_name", "user__last_name", "booth_number", "hall", "event_name", "country")
    inlines = [ItemInline]
    list_per_page = 50
    date_hierarchy = 'created_at'
    autocomplete_fields = ['user']
    
    fieldsets = (
        (None, {"fields": ("user", "title", "notes")}),
        ("Address Information", {"fields": ("address", "city", "state", "postal_code", "country")}),
        ("Booth Details", {"fields": ("booth_number", "hall", "event_name", "event_date")}),
        ("Contact Information", {"fields": ("website", "phone")}),
        ("Timestamps", {"fields": ("created_at", "last_modified"), "classes": ("collapse",)}),
    )
    readonly_fields = ("created_at", "last_modified")
    
    def get_queryset(self, request):
        """Optimize queries with select_related"""
        return super().get_queryset(request).select_related('user')


@admin.register(Item)
class ItemAdmin(admin.ModelAdmin):
    list_display = ("title", "booth", "unit_price", "package_volume", "pieces_per_box", "min_order_quantity")
    list_filter = ("booth__user", "booth", "categories")
    search_fields = ("title", "description", "booth__title", "notes")
    inlines = [ItemImageInline]
    list_per_page = 50
    date_hierarchy = 'created_at'
    autocomplete_fields = ['booth']
    
    fieldsets = (
        (None, {"fields": ("booth", "title", "description", "notes")}),
        ("Pricing", {"fields": ("unit_price", "min_order_quantity")}),
        ("Dimensions", {"fields": ("length", "width", "height", "weight")}),
        ("Packaging", {"fields": ("package_volume", "pieces_per_box")}),
        ("Categories", {"fields": ("categories",)}),
        ("Timestamps", {"fields": ("created_at", "last_modified"), "classes": ("collapse",)}),
    )
    readonly_fields = ("created_at", "last_modified")
    filter_horizontal = ("categories",)
    
    def get_queryset(self, request):
        """Optimize queries with select_related and prefetch_related"""
        return super().get_queryset(request).select_related(
            'booth', 'booth__user'
        ).prefetch_related('categories')


class OrderItemInline(admin.TabularInline):
    model = OrderItem
    extra = 0
    fields = ("item", "quantity", "unit_price", "total_price")
    readonly_fields = ("total_price",)


@admin.register(Order)
class OrderAdmin(admin.ModelAdmin):
    list_display = (
        "id",
        "user",
        "status",
        "event_name",
        "origin_country",
        "created_at",
        "subtotal",
        "shipping_cost",
        "total_cost",
    )
    list_filter = ("status", "origin_country", "event_name", "created_at")
    search_fields = (
        "user__email",
        "user__first_name",
        "user__last_name",
        "event_name",
        "order_notes",
    )
    inlines = [OrderItemInline]
    readonly_fields = ("subtotal", "total_cost", "created_at", "updated_at")
    actions = ["recalculate_totals", "mark_as_open", "mark_as_finalized"]
    list_per_page = 50
    date_hierarchy = 'created_at'
    autocomplete_fields = ['user', 'origin_country', 'shipping_container']
    
    fieldsets = (
        (None, {"fields": ("user", "status")}),
        ("Event Information", {"fields": ("event_name", "origin_country")}),
        ("Shipping", {"fields": ("shipping_container", "shipping_cost")}),
        ("Order Details", {"fields": ("order_notes",)}),
        ("Calculated Totals", {"fields": ("subtotal", "total_cost"), "classes": ("collapse",)}),
        ("Timestamps", {"fields": ("created_at", "updated_at"), "classes": ("collapse",)}),
    )

    def get_queryset(self, request):
        """Optimize queries with select_related"""
        return super().get_queryset(request).select_related(
            'user', 'origin_country', 'shipping_container'
        )

    def recalculate_totals(self, request, queryset):
        """Recalculate totals for selected orders"""
        for order in queryset:
            order.calculate_totals()
        self.message_user(request, f"{queryset.count()} orders have been recalculated.")
    recalculate_totals.short_description = "Recalculate order totals"
    
    def mark_as_open(self, request, queryset):
        """Mark selected orders as open"""
        updated = queryset.update(status='open')
        self.message_user(request, f"{updated} orders marked as open.")
    mark_as_open.short_description = "Mark selected orders as open"
    
    def mark_as_finalized(self, request, queryset):
        """Mark selected orders as finalized"""
        updated = queryset.update(status='finalized')
        self.message_user(request, f"{updated} orders marked as finalized.")
    mark_as_finalized.short_description = "Mark selected orders as finalized"
