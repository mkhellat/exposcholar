#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# View handlers for views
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
Views for Search and Marketplace functionality.
"""
from decimal import Decimal

from django.contrib.auth.decorators import login_required
from django.core.paginator import Paginator
from django.db.models import Q
from django.shortcuts import render

from ..constants import MARKETPLACE_ITEMS_PER_PAGE, MARKETPLACE_PREFETCH
from ..forms import ShippingCalculatorForm
from ..models import Booth, Category, Item, ShippingRate


@login_required
def search(request):
    """
    Search for booths and items across the user's collection
    """
    query = request.GET.get("q", "")

    if query:
        # Search in booths
        booths = Booth.objects.filter(user=request.user).filter(
            Q(title__icontains=query) | Q(notes__icontains=query)
        )

        # Search in items
        items = Item.objects.filter(booth__user=request.user).filter(
            Q(title__icontains=query)
            | Q(price__icontains=query)
            | Q(description__icontains=query)
            | Q(notes__icontains=query)
        )
    else:
        booths = Booth.objects.none()
        items = Item.objects.none()

    return render(
        request,
        "exposcholar/search_results.html",
        {
            "query": query,
            "booths": booths,
            "items": items,
        },
    )


@login_required
def marketplace(request):
    """
    View for browsing user's own items to create orders with enhanced filtering
    """
    # Get all items belonging to the current user with optimized queries
    items = (
        Item.objects.filter(booth__user=request.user)
        .select_related("booth", "booth__user")
        .prefetch_related("categories", "images")
    )

    # Apply filters
    # Search query filter
    query = request.GET.get("q")
    if query:
        items = items.filter(
            Q(title__icontains=query)
            | Q(description__icontains=query)
            | Q(notes__icontains=query)
        )

    # Category filter
    category_id = request.GET.get("category")
    if category_id:
        items = items.filter(categories__id=category_id)

    # Event Name filter
    event_name = request.GET.get("event_name")
    if event_name:
        items = items.filter(booth__event_name__icontains=event_name)

    # Price range filter
    min_price = request.GET.get("min_price")
    max_price = request.GET.get("max_price")
    if min_price:
        try:
            items = items.filter(unit_price__gte=Decimal(min_price))
        except (ValueError, TypeError):
            pass
    if max_price:
        try:
            items = items.filter(unit_price__lte=Decimal(max_price))
        except (ValueError, TypeError):
            pass

    # Volume range filter
    min_volume = request.GET.get("min_volume")
    max_volume = request.GET.get("max_volume")
    if min_volume:
        try:
            items = items.filter(package_volume__gte=Decimal(min_volume))
        except (ValueError, TypeError):
            pass
    if max_volume:
        try:
            items = items.filter(package_volume__lte=Decimal(max_volume))
        except (ValueError, TypeError):
            pass

    # Sort options
    sort_by = request.GET.get("sort", "-created_at")  # Default sort by newest
    valid_sort_fields = {
        "price_asc": "unit_price",
        "price_desc": "-unit_price",
        "title_asc": "title",
        "title_desc": "-title",
        "newest": "-created_at",
        "oldest": "created_at",
        "volume_asc": "volume",
        "volume_desc": "-volume",
    }
    if sort_by in valid_sort_fields:
        items = items.order_by(valid_sort_fields[sort_by])

    # Pagination
    paginator = Paginator(items, MARKETPLACE_ITEMS_PER_PAGE)
    page_number = request.GET.get("page")
    page_obj = paginator.get_page(page_number)

    # Get all distinct event names and categories for filtering
    event_names = (
        Item.objects.filter(booth__user=request.user)
        .values_list("booth__event_name", flat=True)
        .distinct()
        .order_by("booth__event_name")
    )
    categories = Category.objects.filter(user=request.user)

    context = {
        "page_obj": page_obj,
        "event_names": event_names,
        "categories": categories,
        "selected_event_name": event_name,
        "selected_category": category_id,
        "min_price": min_price,
        "max_price": max_price,
        "min_volume": min_volume,
        "max_volume": max_volume,
        "query": query,
        "sort_by": sort_by,
        "current_filters": request.GET.urlencode(),
    }
    return render(request, "exposcholar/marketplace.html", context)


@login_required
def shipping_calculator(request):
    """
    View for calculating shipping costs between countries
    """
    shipping_rates = None

    if request.method == "POST":
        form = ShippingCalculatorForm(request.POST, request=request)
        if form.is_valid():
            origin = form.cleaned_data["origin_country"]
            destination = form.cleaned_data["destination_country"]
            container_type = form.cleaned_data["container_type"]

            # Get shipping rates
            if container_type:
                shipping_rates = ShippingRate.objects.filter(
                    origin_country=origin,
                    destination_country=destination,
                    container_type=container_type,
                ).select_related('origin_country', 'destination_country', 'container_type')
            else:
                shipping_rates = ShippingRate.objects.filter(
                    origin_country=origin, 
                    destination_country=destination
                ).select_related('origin_country', 'destination_country', 'container_type')
    else:
        form = ShippingCalculatorForm(request=request)

    return render(
        request,
        "exposcholar/shipping_calculator.html",
        {"form": form, "shipping_rates": shipping_rates},
    )

