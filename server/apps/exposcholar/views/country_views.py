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
Views for Country management.
"""
from django.contrib import messages
from django.contrib.auth.decorators import login_required
from django.shortcuts import get_object_or_404, redirect, render

from ..constants import (ERROR_PERMISSION_DENIED, SUCCESS_COUNTRY_CREATED,
                         SUCCESS_COUNTRY_DELETED, SUCCESS_COUNTRY_UPDATED)
from ..forms import CountryForm
from ..models import Country


@login_required
def country_list(request):
    """List user's countries and system countries."""
    user_countries = Country.objects.filter(created_by=request.user).order_by('name')
    system_countries = Country.objects.filter(is_system_country=True, is_active=True).order_by('name')
    
    context = {
        'user_countries': user_countries,
        'system_countries': system_countries,
        'total_user_countries': user_countries.count(),
        'total_system_countries': system_countries.count(),
    }
    return render(request, 'exposcholar/country_list.html', context)


@login_required
def country_add(request):
    """Add a new country for the current user."""
    if request.method == 'POST':
        form = CountryForm(request.POST, user=request.user)
        if form.is_valid():
            country = form.save()
            messages.success(request, SUCCESS_COUNTRY_CREATED.format(name=country.name))
            return redirect('exposcholar:country_list')
    else:
        form = CountryForm(user=request.user)
    
    return render(request, 'exposcholar/country_form.html', {
        'form': form,
        'title': 'Add New Country',
        'submit_text': 'Add Country'
    })


@login_required
def country_edit(request, pk):
    """Edit a country (only if user owns it or is admin)."""
    try:
        country = Country.objects.get(pk=pk)
    except Country.DoesNotExist:
        messages.error(request, 'Country not found.')
        return redirect('exposcholar:country_list')
    
    # Check permissions
    if not country.can_edit(request.user):
        messages.error(request, ERROR_PERMISSION_DENIED)
        return redirect('exposcholar:country_list')
    
    if request.method == 'POST':
        form = CountryForm(request.POST, instance=country, user=request.user)
        if form.is_valid():
            country = form.save()
            messages.success(request, SUCCESS_COUNTRY_UPDATED.format(name=country.name))
            return redirect('exposcholar:country_list')
    else:
        form = CountryForm(instance=country, user=request.user)
    
    return render(request, 'exposcholar/country_form.html', {
        'form': form,
        'country': country,
        'title': f'Edit {country.name}',
        'submit_text': 'Update Country'
    })


@login_required
def country_delete(request, pk):
    """Delete a country (only if user owns it or is admin)."""
    try:
        country = Country.objects.get(pk=pk)
    except Country.DoesNotExist:
        messages.error(request, 'Country not found.')
        return redirect('exposcholar:country_list')
    
    # Check permissions
    if not country.can_delete(request.user):
        messages.error(request, ERROR_PERMISSION_DENIED)
        return redirect('exposcholar:country_list')
    
    if request.method == 'POST':
        country_name = country.name
        country.delete()
        messages.success(request, SUCCESS_COUNTRY_DELETED.format(name=country_name))
        return redirect('exposcholar:country_list')
    
    return render(request, 'exposcholar/country_confirm_delete.html', {
        'country': country
    })

