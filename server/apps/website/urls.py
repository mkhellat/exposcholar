#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# URL routing for website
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

from django.urls import path  # pyright: ignore[reportMissingImports]
from . import views

app_name = "website"

urlpatterns = [
    path("", views.index, name="index"),
    path("about/", views.about, name="about"),
    path("contact/", views.contact, name="contact"),
    path("privacy/", views.privacy, name="privacy"),
    path("terms/", views.terms, name="terms"),
    path("search/", views.search, name="search"),
    path("marketplace/", views.marketplace, name="marketplace"),
    path("my-booths/", views.booth_list, name="booth_list"),
    path("booth/<int:pk>/", views.booth_detail, name="booth_detail"),
    path("booth/create/", views.booth_create, name="booth_create"),
    path("booth/<int:pk>/update/", views.booth_update, name="booth_update"),
    path("booth/<int:pk>/delete/", views.booth_delete, name="booth_delete"),
    path("item/<int:pk>/", views.item_detail, name="item_detail"),
    path("item/create/", views.item_create, name="item_create"),
    path("item/<int:pk>/update/", views.item_update, name="item_update"),
    path("item/<int:pk>/delete/", views.item_delete, name="item_delete"),
    path("order/create/", views.order_create, name="order_create"),
    path("order/<int:pk>/", views.order_detail, name="order_detail"),
    path("categories/ajax/", views.category_list, name="category_list"),
]