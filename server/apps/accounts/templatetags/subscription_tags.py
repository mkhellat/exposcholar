#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Django template tags for templatetags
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

from django import template
from apps.accounts.models import SubscriptionPlan

register = template.Library()


@register.filter
def get_plan(value):
    """
    Template filter to get a subscription plan object by ID or directly from a SubscriptionPlan object.
    Usage: {{ plan_id|get_plan }} or {{ plan_obj|get_plan }}
    """
    try:
        # If it's already a SubscriptionPlan object, just return it
        if isinstance(value, SubscriptionPlan):
            return value

        # If it's an integer or a string that can be converted to an integer
        if isinstance(value, int) or (isinstance(value, str) and value.isdigit()):
            plan_id = int(value)
            return SubscriptionPlan.objects.get(id=plan_id)

        return None
    except (SubscriptionPlan.DoesNotExist, ValueError, TypeError, AttributeError):
        # Print debugging info
        print(f"Could not find plan from value: {value}, type: {type(value)}")
        return None