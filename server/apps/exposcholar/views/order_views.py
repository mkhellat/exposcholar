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
Views for Order management.
"""
from decimal import Decimal, InvalidOperation

from django.contrib import messages
from django.contrib.auth.decorators import login_required
from django.http import HttpResponseForbidden, JsonResponse
from django.shortcuts import get_object_or_404, redirect, render
from django.urls import reverse
from django.utils.translation import gettext_lazy as _
from django.views.decorators.http import require_POST

from ..constants import (ERROR_CONTAINER_CAPACITY_EXCEEDED, ERROR_ORDER_EMPTY,
                         ERROR_PERMISSION_DENIED, POPULAR_COUNTRIES,
                         SUCCESS_ITEM_ADDED_TO_ORDER, SUCCESS_ORDER_CREATED,
                         SUCCESS_ORDER_DELETED, SUCCESS_ORDER_FINALIZED,
                         SUCCESS_ORDER_UPDATED)
from ..forms import OrderForm, OrderItemForm, OrderItemFormSet
from ..models import ContainerType, Country, Item, Order, OrderItem
from ..services import OrderService
from ..utils import sanitize_order_decimal_fields


@login_required
def order_list(request):
    """
    View for listing all orders placed by the current user
    """
    orders = (
        Order.objects.filter(user=request.user)
        .select_related('origin_country', 'shipping_container')
        .order_by("-created_at")
    )
    
    # Sanitize decimal fields if needed
    for order in orders:
        try:
            sanitize_order_decimal_fields(order)
        except Exception:
            pass
    
    return render(request, "exposcholar/order_list.html", {"orders": orders})


@login_required
def order_detail(request, pk):
    """
    View for displaying details of a specific order
    """
    order = get_object_or_404(
        Order.objects.select_related('origin_country', 'shipping_container'),
        pk=pk
    )

    # Check if user is the owner of the order
    if order.user != request.user:
        return HttpResponseForbidden(ERROR_PERMISSION_DENIED)

    # Calculate total volume
    total_volume = OrderService.calculate_total_volume(order)

    remaining_capacity = None
    if order.shipping_container:
        remaining_capacity = order.shipping_container.volume - total_volume

    context = {
        "order": order,
        "total_volume": total_volume,
        "remaining_capacity": remaining_capacity,
    }
    return render(request, "exposcholar/order_detail.html", context)


@login_required
def order_create(request):
    """
    View for creating a new order
    """
    if request.method == "POST":
        form = OrderForm(request.POST)
        if form.is_valid():
            order = form.save(commit=False)
            order.user = request.user
            
            # Handle manual container input
            container_input_method = form.cleaned_data.get("container_input_method")
            if container_input_method == "manual":
                manual_name = form.cleaned_data.get("manual_container_name")
                manual_volume = form.cleaned_data.get("manual_container_volume")
                manual_description = form.cleaned_data.get("manual_container_description", "")
                
                # Create or get a custom container type
                custom_container, created = ContainerType.objects.get_or_create(
                    name=f"Custom: {manual_name}",
                    defaults={
                        'description': manual_description,
                        'volume': manual_volume
                    }
                )
                
                if not created:
                    custom_container.volume = manual_volume
                    custom_container.description = manual_description
                    custom_container.save()
                
                order.shipping_container = custom_container
            
            order.save()
            messages.success(request, SUCCESS_ORDER_CREATED)
            return redirect("exposcholar:order_add_items", pk=order.pk)
    else:
        form = OrderForm()

    # Get popular countries
    popular_countries = Country.objects.filter(
        name__in=POPULAR_COUNTRIES
    ).order_by("name")
    
    return render(request, "exposcholar/order_form.html", {
        "form": form,
        "popular_countries": popular_countries
    })


@login_required
def order_update(request, pk):
    """
    View for updating an existing order
    """
    order = get_object_or_404(Order, pk=pk)

    # Check if user is the owner of the order
    if order.user != request.user:
        return HttpResponseForbidden(ERROR_PERMISSION_DENIED)

    if request.method == "POST":
        form = OrderForm(request.POST, instance=order)
        if form.is_valid():
            form.save()
            OrderService.calculate_order_totals(order)
            messages.success(request, SUCCESS_ORDER_UPDATED)
            return redirect("exposcholar:order_detail", pk=order.pk)
    else:
        form = OrderForm(instance=order)

    return render(request, "exposcholar/order_form.html", {"form": form, "order": order})


@login_required
def order_delete(request, pk):
    """
    View for deleting an existing order
    """
    order = get_object_or_404(Order, pk=pk)

    # Check if user is the owner of the order
    if order.user != request.user:
        return HttpResponseForbidden(ERROR_PERMISSION_DENIED)

    if request.method == "POST":
        order.delete()
        messages.success(request, SUCCESS_ORDER_DELETED)
        return redirect("exposcholar:order_list")

    return render(request, "exposcholar/order_confirm_delete.html", {"order": order})


@login_required
def order_add_items(request, pk):
    """
    View for adding items to an order
    """
    order = get_object_or_404(Order, pk=pk)

    # Check if user is the owner of the order
    if order.user != request.user:
        return HttpResponseForbidden(ERROR_PERMISSION_DENIED)

    form = OrderItemForm(request.POST or None, user=request.user)
    item_formset = OrderItemFormSet(
        request.POST or None, 
        instance=order, 
        prefix="order_items",
        queryset=OrderItem.objects.filter(order=order).select_related('item')
    )

    if request.method == "POST":
        if form.is_valid():
            item = form.cleaned_data["item"]
            quantity = form.cleaned_data["quantity"]

            # Use service to add item
            success, message, order_item = OrderService.add_item_to_order(order, item, quantity)
            
            if success:
                messages.success(request, SUCCESS_ITEM_ADDED_TO_ORDER)
            else:
                messages.error(request, message)
            
            return redirect("exposcholar:order_add_items", pk=order.pk)
        
        elif item_formset.is_valid():
            item_formset.save()
            messages.success(request, _("Order items updated successfully."))
            OrderService.calculate_order_totals(order)
            return redirect("exposcholar:order_add_items", pk=order.pk)

    # Calculate volumes
    order_items = OrderItem.objects.filter(order=order).select_related("item__booth")
    total_volume = OrderService.calculate_total_volume(order)

    remaining_capacity = None
    if order.shipping_container:
        remaining_capacity = order.shipping_container.volume - total_volume

    # Prepare item data for JavaScript
    available_items_data = []
    items_queryset = Item.objects.filter(booth__user=request.user)
    for item in items_queryset:
        try:
            available_items_data.append({
                "id": item.id,
                "title": item.title or f"Item {item.id}",
                "package_volume": float(item.package_volume) if item.package_volume else None,
                "min_order_quantity": int(item.min_order_quantity) if item.min_order_quantity else None,
                "pieces_per_box": int(item.pieces_per_box) if item.pieces_per_box else None
            })
        except Exception:
            continue

    context = {
        "order": order,
        "form": form,
        "item_formset": item_formset,
        "order_items": order_items,
        "total_volume": total_volume,
        "remaining_capacity": remaining_capacity,
        "available_items_data": available_items_data,
    }
    return render(request, "exposcholar/order_add_items.html", context)


@login_required
def order_remove_item(request, order_pk, item_pk):
    """
    View for removing an item from an order
    """
    order = get_object_or_404(Order, pk=order_pk)
    order_item = get_object_or_404(OrderItem, pk=item_pk, order=order)

    # Check if user is the owner of the order
    if order.user != request.user:
        return HttpResponseForbidden(ERROR_PERMISSION_DENIED)

    if request.method == "POST":
        success, message = OrderService.remove_item_from_order(order, item_pk)
        if success:
            messages.success(request, message)
        else:
            messages.error(request, message)
        return redirect("exposcholar:order_add_items", pk=order.pk)

    return render(
        request,
        "exposcholar/order_item_confirm_delete.html",
        {"order": order, "order_item": order_item},
    )


@login_required
def order_finalize(request, pk):
    """
    View for finalizing an order
    """
    order = get_object_or_404(Order, pk=pk)

    # Check if user is the owner of the order
    if order.user != request.user:
        return HttpResponseForbidden(ERROR_PERMISSION_DENIED)

    # Check if order has items
    if not order.items.exists():
        messages.error(request, ERROR_ORDER_EMPTY)
        return redirect("exposcholar:order_add_items", pk=order.pk)

    # Check capacity
    fits, error = OrderService.check_container_capacity(order)
    if not fits:
        messages.error(request, error)
        return redirect("exposcholar:order_add_items", pk=order.pk)

    if request.method == "POST":
        order.status = "finalized"
        order.save()
        messages.success(request, SUCCESS_ORDER_FINALIZED)
        return redirect("exposcholar:order_detail", pk=order.pk)

    # Calculate volumes for display
    total_volume = OrderService.calculate_total_volume(order)
    remaining_capacity = None
    exceeded_by = None
    
    if order.shipping_container:
        remaining_capacity = order.shipping_container.volume - total_volume
        if remaining_capacity < 0:
            exceeded_by = abs(remaining_capacity)

    context = {
        "order": order,
        "total_volume": total_volume,
        "remaining_capacity": remaining_capacity,
        "exceeded_by": exceeded_by,
    }
    return render(request, "exposcholar/order_finalize.html", context)


@login_required
def order_toggle_status(request, pk):
    """Toggle order status between open and finalized."""
    order = get_object_or_404(Order, pk=pk, user=request.user)

    if request.method == "POST":
        if order.status == "finalized":
            order.status = "open"
            messages.success(request, _("Order status changed to Open."))
        elif order.status == "open":
            order.status = "finalized"
            messages.success(request, _("Order status changed to Finalized."))
        order.save()
    
    return redirect("exposcholar:order_detail", pk=order.pk)


@login_required
def get_open_orders(request):
    """
    API endpoint to get user's open (pending) orders
    """
    orders = Order.objects.filter(user=request.user, status="open").values(
        "id", "created_at"
    )
    return JsonResponse(
        {"orders": list(orders), "create_order_url": reverse("exposcholar:order_create")}
    )


@login_required
@require_POST
def add_to_order(request, order_id, item_id):
    """
    API endpoint to add an item to an order from marketplace.
    
    IMPORTANT: Quantity represents NUMBER OF PACKAGES, not individual items.
    """
    try:
        order = get_object_or_404(Order, id=order_id, user=request.user)
        item = get_object_or_404(Item, id=item_id, booth__user=request.user)
        package_quantity = int(request.POST.get("quantity", 1))

        # Calculate minimum package quantity for validation message
        items_per_box = item.pieces_per_box if item.pieces_per_box and item.pieces_per_box > 0 else 1
        min_package_quantity = (item.min_order_quantity + items_per_box - 1) // items_per_box
        
        # Validate minimum before calling service
        if package_quantity < min_package_quantity:
            return JsonResponse({
                "success": False,
                "error": (
                    f"Minimum package quantity is {min_package_quantity} packages. "
                    f"Each package contains {items_per_box} items. "
                    f"MOQ is {item.min_order_quantity} items."
                ),
            }, status=400)

        # Use service to add item
        success, message, order_item = OrderService.add_item_to_order(order, item, package_quantity)
        
        if success:
            # Calculate total items for message
            total_items = package_quantity * items_per_box
            
            # Create clear message
            if items_per_box > 1:
                msg = (
                    f'Added {package_quantity} packages ({total_items} items) '
                    f'of {item.title or "Untitled Item"} to order #{order.id}'
                )
            else:
                msg = f'Added {package_quantity} x {item.title or "Untitled Item"} to order #{order.id}'
            
            return JsonResponse({
                "success": True,
                "message": msg,
                "order_item": {
                    "id": order_item.id,
                    "package_quantity": package_quantity,
                    "total_items": total_items,
                    "items_per_box": items_per_box,
                }
            })
        else:
            return JsonResponse({
                "success": False,
                "error": message,
            }, status=400)

    except ValueError:
        return JsonResponse({
            "success": False, 
            "error": "Invalid quantity. Please enter a valid number of packages."
        }, status=400)

