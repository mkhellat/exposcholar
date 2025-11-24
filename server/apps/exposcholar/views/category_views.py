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
Views for Category management.
"""
from django.contrib import messages
from django.contrib.auth.decorators import login_required
from django.http import JsonResponse
from django.shortcuts import get_object_or_404, redirect, render

from ..constants import (SUCCESS_CATEGORY_CREATED, SUCCESS_CATEGORY_DELETED,
                         SUCCESS_CATEGORY_UPDATED)
from ..forms import CategoryForm
from ..models import Category


@login_required
def category_list(request):
    """
    Display a list of all categories created by the current user.
    Also handles AJAX requests for Select2 category selection.
    """
    categories = Category.objects.filter(user=request.user)

    # Handle search query for Select2 AJAX
    query = request.GET.get("q", "").strip()
    if query:
        categories = categories.filter(name__icontains=query)

    # Return JSON response for Select2 AJAX requests
    if request.GET.get("format") == "json":
        results = [
            {
                "id": category.id,
                "name": category.name,
                "description": category.description or "",
            }
            for category in categories
        ]
        # If the user typed a name that doesn't exist, add it as a creatable option
        if query and not categories.filter(name__iexact=query).exists():
            results.insert(0, {"id": query, "name": query, "description": ""})
        return JsonResponse({"categories": results})

    return render(request, "exposcholar/category_list.html", {"categories": categories})


@login_required
def category_create(request):
    """
    Handle creation of a new category
    """
    if request.method == "POST":
        form = CategoryForm(request.POST)
        if form.is_valid():
            category = form.save(commit=False)
            category.user = request.user
            category.save()
            messages.success(request, SUCCESS_CATEGORY_CREATED)
            return redirect("exposcholar:category_list")
    else:
        form = CategoryForm()

    return render(
        request,
        "exposcholar/category_form.html",
        {
            "form": form,
            "title": "Add New Category",
        },
    )


@login_required
def category_update(request, pk):
    """
    Handle updating an existing category
    """
    category = get_object_or_404(Category, pk=pk, user=request.user)

    if request.method == "POST":
        form = CategoryForm(request.POST, instance=category)
        if form.is_valid():
            form.save()
            messages.success(request, SUCCESS_CATEGORY_UPDATED)
            return redirect("exposcholar:category_list")
    else:
        form = CategoryForm(instance=category)

    return render(
        request,
        "exposcholar/category_form.html",
        {
            "form": form,
            "category": category,
            "title": "Edit Category",
        },
    )


@login_required
def category_delete(request, pk):
    """
    Handle deletion of an existing category
    """
    category = get_object_or_404(Category, pk=pk, user=request.user)

    if request.method == "POST":
        category.delete()
        messages.success(request, SUCCESS_CATEGORY_DELETED)
        return redirect("exposcholar:category_list")

    return render(
        request,
        "exposcholar/category_confirm_delete.html",
        {
            "category": category,
        },
    )

