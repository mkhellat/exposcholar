#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# View handlers for website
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

from django.http import JsonResponse  # pyright: ignore[reportMissingImports]
from django.shortcuts import render  # pyright: ignore[reportMissingImports]
from .models import Category

def index(request):
    # Check if user is admin/superuser and render admin home
    if request.user.is_authenticated and (request.user.is_staff or request.user.is_superuser):
        from apps.accounts.models import CustomUser, Subscription, SubscriptionPayment
        from django.db.models import Sum, Count  # pyright: ignore[reportMissingImports]
        from django.utils import timezone  # pyright: ignore[reportMissingImports]
        from datetime import timedelta
        
        # Calculate real statistics
        total_users = CustomUser.objects.count()
        active_subscriptions = Subscription.objects.filter(status='active').count()
        total_payments = SubscriptionPayment.objects.count()
        pending_payments = SubscriptionPayment.objects.filter(status='pending').count()
        
        # Calculate monthly revenue
        month_start = timezone.now().replace(day=1, hour=0, minute=0, second=0, microsecond=0)
        monthly_revenue = SubscriptionPayment.objects.filter(
            status='approved',
            payment_date__gte=month_start
        ).aggregate(total=Sum('amount'))['total'] or 0
        
        # Calculate growth rate (simplified - comparing this month to last month)
        last_month_start = (month_start - timedelta(days=1)).replace(day=1)
        last_month_revenue = SubscriptionPayment.objects.filter(
            status='approved',
            payment_date__gte=last_month_start,
            payment_date__lt=month_start
        ).aggregate(total=Sum('amount'))['total'] or 0
        
        if last_month_revenue > 0:
            growth_rate = ((monthly_revenue - last_month_revenue) / last_month_revenue) * 100
        else:
            growth_rate = 0
        
        # Get recent activities from audit logs
        from apps.accounts.audit_logging import AuditLog
        recent_activities = AuditLog.objects.order_by('-timestamp')[:10]
        
        context = {
            'total_users': total_users,
            'active_subscriptions': active_subscriptions,
            'total_payments': total_payments,
            'pending_payments': pending_payments,
            'monthly_revenue': monthly_revenue,
            'growth_rate': round(growth_rate, 1),
            'recent_activities': recent_activities,
        }
        return render(request, 'admin_home.html', context)
    return render(request, 'website/home.html')

def about(request):
    return render(request, 'website/about.html')

def contact(request):
    return render(request, 'website/contact.html')

def privacy(request):
    return render(request, 'website/privacy.html')

def terms(request):
    return render(request, 'website/terms.html')

def search(request):
    return render(request, 'website/search.html')

def marketplace(request):
    return render(request, 'website/marketplace.html')

def booth_list(request):
    return render(request, 'website/booth_list.html')

def booth_detail(request, pk):
    return render(request, 'website/booth_detail.html', {'pk': pk})

def booth_create(request):
    return render(request, 'website/booth_create.html')

def booth_update(request, pk):
    return render(request, 'website/booth_update.html', {'pk': pk})

def booth_delete(request, pk):
    return render(request, 'website/booth_delete.html', {'pk': pk})

def item_detail(request, pk):
    return render(request, 'website/item_detail.html', {'pk': pk})

def item_create(request):
    return render(request, 'website/item_create.html')

def item_update(request, pk):
    return render(request, 'website/item_update.html', {'pk': pk})

def item_delete(request, pk):
    return render(request, 'website/item_delete.html', {'pk': pk})

def order_create(request):
    return render(request, 'website/order_create.html')

def order_detail(request, pk):
    return render(request, 'website/order_detail.html', {'pk': pk})

def category_list(request):
    q = request.GET.get("q", "")
    user = request.user
    categories = Category.objects.filter(user=user)
    if q:
        categories = categories.filter(name__istartswith=q)
    data = {
        "categories": [
            {"id": c.id, "name": c.name}
            for c in categories.order_by("name")
        ]
    }
    return JsonResponse(data)
