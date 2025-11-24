#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# URL routing for exposcholar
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

from django.urls import path

from . import views

app_name = "exposcholar"

urlpatterns = [
    # Booth URLs
    path("", views.booth_list, name="booth_list"),
    path("booth/new/", views.booth_create, name="booth_create"),
    path("booth/<int:pk>/", views.booth_detail, name="booth_detail"),
    path("booth/<int:pk>/edit/", views.booth_update, name="booth_update"),
    path("booth/<int:pk>/delete/", views.booth_delete, name="booth_delete"),
    # Category URLs
    path("categories/", views.category_list, name="category_list"),
    path("categories/new/", views.category_create, name="category_create"),
    path("categories/<int:pk>/edit/", views.category_update, name="category_update"),
    path("categories/<int:pk>/delete/", views.category_delete, name="category_delete"),
    # Contact URLs
    path(
        "booth/<int:booth_pk>/contact/new/", views.contact_create, name="contact_create"
    ),
    path("contact/<int:pk>/edit/", views.contact_update, name="contact_update"),
    path("contact/<int:pk>/delete/", views.contact_delete, name="contact_delete"),
    # Item URLs
    path("booth/<int:booth_pk>/item/new/", views.item_create, name="item_create"),
    path("item/<int:pk>/", views.item_detail, name="item_detail"),
    path("item/<int:pk>/edit/", views.item_update, name="item_update"),
    path("item/<int:pk>/remove-from-orders/", views.item_remove_from_orders, name="item_remove_from_orders"),
    path("item/<int:pk>/delete/", views.item_delete, name="item_delete"),
    # Marketplace URLs
    path("marketplace/", views.marketplace, name="marketplace"),
    path(
        "marketplace/item/<int:pk>/",
        views.item_public_detail,
        name="item_public_detail",
    ),
    # API endpoints
    path("api/open-orders/", views.get_open_orders, name="get_open_orders"),
    path(
        "api/orders/<int:order_id>/add-item/<int:item_id>/",
        views.add_to_order,
        name="add_to_order",
    ),
    # Shipping Calculator
    path("shipping-calculator/", views.shipping_calculator, name="shipping_calculator"),
    # Order URLs
    path("orders/", views.order_list, name="order_list"),
    path("orders/new/", views.order_create, name="order_create"),
    path("orders/<int:pk>/", views.order_detail, name="order_detail"),
    path("orders/<int:pk>/edit/", views.order_update, name="order_update"),
    path("orders/<int:pk>/delete/", views.order_delete, name="order_delete"),
    path("orders/<int:pk>/add-items/", views.order_add_items, name="order_add_items"),
    path(
        "orders/<int:order_pk>/remove-item/<int:item_pk>/",
        views.order_remove_item,
        name="order_remove_item",
    ),
    path("orders/<int:pk>/finalize/", views.order_finalize, name="order_finalize"),
    path(
        "orders/<int:pk>/toggle-status/",
        views.order_toggle_status,
        name="order_toggle_status",
    ),
    # Search URL
    path("search/", views.search, name="search"),
    # Country Management URLs
    path("countries/", views.country_list, name="country_list"),
    path("countries/add/", views.country_add, name="country_add"),
    path("countries/<int:pk>/edit/", views.country_edit, name="country_edit"),
    path("countries/<int:pk>/delete/", views.country_delete, name="country_delete"),
]
