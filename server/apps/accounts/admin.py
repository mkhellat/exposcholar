#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Django admin configuration for accounts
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

from django.contrib import admin
from django.contrib.auth.admin import UserAdmin
from django.utils import timezone
from django.utils.translation import gettext_lazy as _

from .forms import CustomUserCreationForm
from .models import (CustomUser, Subscription, SubscriptionPayment,
                     SubscriptionPlan)


class CustomUserAdmin(UserAdmin):
    add_form = CustomUserCreationForm
    model = CustomUser
    list_display = ("email", "first_name", "last_name", "is_staff", "is_active")
    list_filter = ("is_staff", "is_active")
    fieldsets = (
        (None, {"fields": ("email", "password")}),
        (
            _("Personal info"),
            {"fields": ("first_name", "last_name", "bio", "profile_picture")},
        ),
        (
            _("Permissions"),
            {
                "fields": (
                    "is_active",
                    "is_staff",
                    "is_superuser",
                    "groups",
                    "user_permissions",
                )
            },
        ),
        (_("Important dates"), {"fields": ("last_login", "date_joined")}),
    )
    add_fieldsets = (
        (
            None,
            {
                "classes": ("wide",),
                "fields": (
                    "email",
                    "first_name",
                    "last_name",
                    "password1",
                    "password2",
                ),
            },
        ),
    )
    search_fields = ("email", "first_name", "last_name")
    ordering = ("email",)


@admin.register(SubscriptionPlan)
class SubscriptionPlanAdmin(admin.ModelAdmin):
    list_display = [
        "name",
        "price_monthly",
        "price_yearly",
        "max_booths",
        "max_items",
        "is_active",
    ]
    list_filter = ["is_active"]
    search_fields = ["name"]


class SubscriptionPaymentInline(admin.TabularInline):
    model = SubscriptionPayment
    extra = 0
    readonly_fields = [
        "payment_date",
        "amount",
        "status",
        "verification_date",
        "verified_by",
    ]
    can_delete = False


@admin.register(Subscription)
class SubscriptionAdmin(admin.ModelAdmin):
    list_display = [
        "id",
        "user_email",
        "plan",
        "status",
        "payment_frequency",
        "start_date",
        "end_date",
    ]
    list_filter = ["status", "payment_frequency", "plan"]
    search_fields = ["user__email", "user__first_name", "user__last_name"]
    readonly_fields = ["user", "plan", "start_date", "end_date"]
    inlines = [SubscriptionPaymentInline]

    def user_email(self, obj):
        return obj.user.email

    user_email.short_description = "User Email"


@admin.register(SubscriptionPayment)
class SubscriptionPaymentAdmin(admin.ModelAdmin):
    list_display = [
        "id",
        "user_email",
        "subscription_plan",
        "amount",
        "payment_date",
        "status",
        "reference_number",
    ]
    list_filter = ["status", "payment_date", "verification_date"]
    search_fields = [
        "subscription__user__email",
        "reference_number",
        "transaction_details",
    ]
    readonly_fields = [
        "subscription",
        "amount",
        "payment_date",
        "reference_number",
        "transaction_details",
        "verification_date",
        "verified_by",
    ]
    actions = ["approve_payments", "reject_payments"]

    def user_email(self, obj):
        return obj.subscription.user.email

    user_email.short_description = "User Email"

    def subscription_plan(self, obj):
        return obj.subscription.plan.name

    subscription_plan.short_description = "Plan"

    def approve_payments(self, request, queryset):
        for payment in queryset.filter(status="pending"):
            payment.approve_payment(verified_by=request.user)
        self.message_user(
            request,
            f"{queryset.filter(status='approved').count()} payment(s) have been approved.",
        )

    approve_payments.short_description = "Approve selected payments"

    def reject_payments(self, request, queryset):
        for payment in queryset.filter(status="pending"):
            payment.reject_payment(verified_by=request.user)
        self.message_user(
            request,
            f"{queryset.filter(status='rejected').count()} payment(s) have been rejected.",
        )

    reject_payments.short_description = "Reject selected payments"

    def get_actions(self, request):
        actions = super().get_actions(request)
        if not request.user.is_superuser:
            if "approve_payments" in actions:
                del actions["approve_payments"]
            if "reject_payments" in actions:
                del actions["reject_payments"]
        return actions


admin.site.register(CustomUser, CustomUserAdmin)
