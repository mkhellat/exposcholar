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
Views for Contact management.
"""
from django.contrib import messages
from django.contrib.auth.decorators import login_required
from django.http import HttpResponseForbidden
from django.shortcuts import get_object_or_404, redirect, render

from ..constants import (ERROR_PERMISSION_DENIED, SUCCESS_CONTACT_CREATED,
                         SUCCESS_CONTACT_DELETED, SUCCESS_CONTACT_UPDATED)
from ..forms import ContactForm
from ..models import Booth, Contact


@login_required
def contact_create(request, booth_pk):
    """
    Handle creation of a new contact for a booth
    """
    booth = get_object_or_404(Booth, pk=booth_pk, user=request.user)

    if request.method == "POST":
        form = ContactForm(request.POST)
        if form.is_valid():
            contact = form.save(commit=False)
            contact.booth = booth
            contact.save()
            messages.success(request, SUCCESS_CONTACT_CREATED)
            return redirect("exposcholar:booth_detail", pk=booth.pk)
    else:
        form = ContactForm()

    return render(
        request,
        "exposcholar/contact_form.html",
        {
            "form": form,
            "booth": booth,
            "title": "Add New Contact",
        },
    )


@login_required
def contact_update(request, pk):
    """
    Handle updating an existing contact
    """
    contact = get_object_or_404(Contact, pk=pk)
    booth = contact.booth

    # Check if user owns the booth
    if booth.user != request.user:
        return HttpResponseForbidden(ERROR_PERMISSION_DENIED)

    if request.method == "POST":
        form = ContactForm(request.POST, instance=contact)
        if form.is_valid():
            form.save()
            messages.success(request, SUCCESS_CONTACT_UPDATED)
            return redirect("exposcholar:booth_detail", pk=booth.pk)
    else:
        form = ContactForm(instance=contact)

    return render(
        request,
        "exposcholar/contact_form.html",
        {
            "form": form,
            "booth": booth,
            "contact": contact,
            "title": "Edit Contact",
        },
    )


@login_required
def contact_delete(request, pk):
    """
    Handle deletion of an existing contact
    """
    contact = get_object_or_404(Contact, pk=pk)
    booth = contact.booth

    # Check if user owns the booth
    if booth.user != request.user:
        return HttpResponseForbidden(ERROR_PERMISSION_DENIED)

    if request.method == "POST":
        contact.delete()
        messages.success(request, SUCCESS_CONTACT_DELETED)
        return redirect("exposcholar:booth_detail", pk=booth.pk)

    return render(
        request,
        "exposcholar/contact_confirm_delete.html",
        {
            "contact": contact,
        },
    )

