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
Views for Item management.
"""
from django.contrib import messages
from django.contrib.auth.decorators import login_required
from django.http import HttpResponseForbidden
from django.shortcuts import get_object_or_404, redirect, render

from ..constants import (ERROR_ITEM_QUOTA_EXCEEDED, ERROR_PERMISSION_DENIED,
                         SUCCESS_ITEM_CREATED, SUCCESS_ITEM_DELETED,
                         SUCCESS_ITEM_UPDATED)
from ..forms import ItemForm
from ..models import Booth, Item
from ..services import ItemService
from ..utils import sanitize_item_decimal_fields


@login_required
def item_create(request, booth_pk):
    """
    Handle creation of a new item associated with a specific booth
    """
    booth = get_object_or_404(Booth, pk=booth_pk, user=request.user)

    # Check if user has reached their item quota
    if not request.user.can_create_item():
        messages.error(request, ERROR_ITEM_QUOTA_EXCEEDED)
        return redirect("accounts:subscription")

    if request.method == "POST":
        form = ItemForm(request.POST, request.FILES, user=request.user)
        if form.is_valid():
            item_data = {
                field: form.cleaned_data[field]
                for field in form.cleaned_data
                if field in [f.name for f in Item._meta.get_fields() if not f.many_to_many]
            }
            
            categories = form.cleaned_data.get("categories", [])
            images = request.FILES.getlist("images", [])
            
            # Create item using service
            item = ItemService.create_item(
                booth=booth,
                item_data=item_data,
                categories=categories,
                images=images
            )

            messages.success(request, SUCCESS_ITEM_CREATED)
            return redirect("exposcholar:booth_detail", pk=booth.pk)
    else:
        form = ItemForm(user=request.user)

    return render(
        request,
        "exposcholar/item_form.html",
        {
            "form": form,
            "booth": booth,
            "title": "Add New Item",
        },
    )


@login_required
def item_detail(request, pk):
    """
    Display details of a specific item
    """
    item = get_object_or_404(Item.objects.prefetch_related("categories", "images"), pk=pk)

    # Check if the user is the owner of the booth
    if item.booth.user != request.user:
        return HttpResponseForbidden(ERROR_PERMISSION_DENIED)

    # Sanitize decimal fields if needed
    try:
        sanitize_item_decimal_fields(item)
    except Exception:
        pass

    return render(request, "exposcholar/item_detail.html", {"item": item})


@login_required
def item_update(request, pk):
    """
    View for updating an existing item
    """
    item = get_object_or_404(Item, pk=pk)
    booth = item.booth

    # Make sure the user owns the booth
    if booth.user != request.user:
        return HttpResponseForbidden(ERROR_PERMISSION_DENIED)

    # Check if item can be edited
    can_edit, orders_using_item = ItemService.can_edit_item(item)
    
    if not can_edit:
        return render(
            request,
            "exposcholar/item_edit_protected.html",
            {
                "item": item,
                "booth": booth,
                "orders_using_item": orders_using_item,
            },
        )

    if request.method == "POST":
        form = ItemForm(request.POST, request.FILES, instance=item, user=request.user)
        if form.is_valid():
            item_data = {
                field: form.cleaned_data[field]
                for field in form.cleaned_data
                if field in [f.name for f in Item._meta.get_fields() if not f.many_to_many]
            }
            
            categories = form.cleaned_data.get("categories", [])
            removed_image_ids = request.POST.getlist("removed_images")
            primary_image_id = request.POST.get("primary_image_id")
            new_images = request.FILES.getlist("images", [])
            
            # Update item using service
            ItemService.update_item(
                item=item,
                item_data=item_data,
                categories=categories,
                new_images=new_images,
                removed_image_ids=removed_image_ids,
                primary_image_id=primary_image_id
            )

            messages.success(request, SUCCESS_ITEM_UPDATED)
            return redirect("exposcholar:item_detail", pk=item.pk)
    else:
        form = ItemForm(instance=item, user=request.user)

    return render(
        request,
        "exposcholar/item_form.html",
        {
            "form": form,
            "booth": booth,
            "item": item,
            "title": "Edit Item",
        },
    )


@login_required
def item_remove_from_orders(request, pk):
    """
    View for removing an item from all orders so it can be edited
    """
    item = get_object_or_404(Item, pk=pk)
    booth = item.booth

    # Make sure the user owns the booth
    if booth.user != request.user:
        return HttpResponseForbidden(ERROR_PERMISSION_DENIED)

    # Get orders using this item
    _, orders_using_item = ItemService.can_edit_item(item)

    if request.method == "POST":
        # Remove item from all orders
        count = ItemService.remove_item_from_orders(item)
        
        messages.success(
            request, 
            f"Item '{item.title or f'Item {item.id}'}' has been removed from {count} order(s) and can now be edited."
        )
        return redirect("exposcholar:item_update", pk=item.pk)

    # Show confirmation page
    return render(
        request,
        "exposcholar/item_remove_from_orders_confirm.html",
        {
            "item": item,
            "booth": booth,
            "orders_using_item": orders_using_item,
        },
    )


@login_required
def item_delete(request, pk):
    """
    Handle deletion of an existing item
    """
    item = get_object_or_404(Item, pk=pk)
    booth_pk = item.booth.pk

    # Check if the user is the owner of the booth
    if item.booth.user != request.user:
        return HttpResponseForbidden(ERROR_PERMISSION_DENIED)

    if request.method == "POST":
        item.delete()
        messages.success(request, SUCCESS_ITEM_DELETED)
        return redirect("exposcholar:booth_detail", pk=booth_pk)

    return render(request, "exposcholar/item_confirm_delete.html", {"item": item})


@login_required
def item_public_detail(request, pk):
    """
    View for displaying item details for order selection
    """
    item = get_object_or_404(Item, pk=pk, booth__user=request.user)
    return render(request, "exposcholar/item_public_detail.html", {"item": item})

