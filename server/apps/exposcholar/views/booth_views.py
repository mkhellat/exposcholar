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
Views for Booth management.
"""
from django.contrib import messages
from django.contrib.auth.decorators import login_required
from django.db.models import Q
from django.http import HttpResponseForbidden
from django.shortcuts import get_object_or_404, redirect, render

from ..constants import (ERROR_PERMISSION_DENIED, SUCCESS_BOOTH_CREATED,
                         SUCCESS_BOOTH_DELETED, SUCCESS_BOOTH_UPDATED)
from ..models import Booth
from ..forms import BoothForm
from ..services import BoothService


@login_required
def booth_list(request):
    """
    Display a list of all booths created by the current user
    """
    booths = Booth.objects.filter(user=request.user).select_related('user').order_by("-created_at")

    # Handle search query
    query = request.GET.get("q", "")
    if query:
        booths = booths.filter(Q(title__icontains=query) | Q(notes__icontains=query))

    return render(
        request, "exposcholar/booth_list.html", {"booths": booths, "query": query}
    )


@login_required
def booth_create(request):
    """
    Handle creation of a new booth
    """
    from ..constants import ERROR_BOOTH_QUOTA_EXCEEDED
    
    # Check if user has reached their booth quota
    if not request.user.can_create_booth():
        messages.error(request, ERROR_BOOTH_QUOTA_EXCEEDED)
        return redirect("accounts:subscription")

    if request.method == "POST":
        form = BoothForm(request.POST, request.FILES)
        if form.is_valid():
            booth_data = {
                field: form.cleaned_data[field]
                for field in form.cleaned_data
                if field in [f.name for f in Booth._meta.get_fields()]
            }
            
            # Get media files
            media_files = request.FILES.getlist("media", [])
            images_files = request.FILES.getlist("images", [])
            videos_files = request.FILES.getlist("videos", [])
            
            # Separate images and videos
            all_media = list(media_files) + list(images_files) + list(videos_files)
            images = [f for f in all_media if f.content_type.startswith("image/")]
            videos = [f for f in all_media if f.content_type.startswith("video/")]
            
            # Create booth using service
            booth = BoothService.create_booth(
                user=request.user,
                booth_data=booth_data,
                images=images,
                videos=videos
            )

            messages.success(request, SUCCESS_BOOTH_CREATED)
            return redirect("exposcholar:booth_detail", pk=booth.pk)
    else:
        form = BoothForm()

    return render(
        request,
        "exposcholar/booth_form.html",
        {
            "form": form,
            "title": "Add New Booth",
        },
    )


@login_required
def booth_detail(request, pk):
    """
    Display details of a specific booth and its associated items
    """
    booth = get_object_or_404(
        Booth.objects.prefetch_related('items__categories', 'items__images'),
        pk=pk,
        user=request.user
    )
    items = booth.items.all().order_by("-created_at")

    # Handle search query for items within this booth
    query = request.GET.get("q", "")
    if query:
        items = items.filter(
            Q(title__icontains=query)
            | Q(price__icontains=query)
            | Q(description__icontains=query)
            | Q(notes__icontains=query)
        )

    return render(
        request,
        "exposcholar/booth_detail.html",
        {
            "booth": booth,
            "items": items,
            "query": query,
        },
    )


@login_required
def booth_update(request, pk):
    """
    View for updating an existing booth
    """
    booth = get_object_or_404(Booth, pk=pk, user=request.user)

    if request.method == "POST":
        form = BoothForm(request.POST, request.FILES, instance=booth)
        if form.is_valid():
            booth_data = {
                field: form.cleaned_data[field]
                for field in form.cleaned_data
                if field in [f.name for f in Booth._meta.get_fields()]
            }
            
            # Get removed items
            removed_image_ids = request.POST.getlist("removed_images")
            removed_video_ids = request.POST.getlist("removed_videos")
            
            # Get primary selections
            primary_image_id = request.POST.get("primary_image_id")
            primary_video_id = request.POST.get("primary_video_id")
            
            # Get new media files
            media_files = request.FILES.getlist("media", [])
            images_files = request.FILES.getlist("images", [])
            videos_files = request.FILES.getlist("videos", [])
            
            # Separate images and videos
            all_media = list(media_files) + list(images_files) + list(videos_files)
            new_images = [f for f in all_media if f.content_type.startswith("image/")]
            new_videos = [f for f in all_media if f.content_type.startswith("video/")]
            
            # Update booth using service
            BoothService.update_booth(
                booth=booth,
                booth_data=booth_data,
                new_images=new_images,
                new_videos=new_videos,
                removed_image_ids=removed_image_ids,
                removed_video_ids=removed_video_ids,
                primary_image_id=primary_image_id,
                primary_video_id=primary_video_id
            )

            messages.success(request, SUCCESS_BOOTH_UPDATED)
            return redirect("exposcholar:booth_detail", pk=booth.pk)
    else:
        form = BoothForm(instance=booth)

    return render(
        request,
        "exposcholar/booth_form.html",
        {
            "form": form,
            "booth": booth,
            "title": "Edit Booth",
        },
    )


@login_required
def booth_delete(request, pk):
    """
    Handle deletion of an existing booth
    """
    booth = get_object_or_404(Booth, pk=pk)

    # Check if the user is the owner of the booth
    if booth.user != request.user:
        return HttpResponseForbidden(ERROR_PERMISSION_DENIED)

    if request.method == "POST":
        booth.delete()
        messages.success(request, SUCCESS_BOOTH_DELETED)
        return redirect("exposcholar:booth_list")

    return render(request, "exposcholar/booth_confirm_delete.html", {"booth": booth})

