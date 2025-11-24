#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# URL routing for accounts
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

# pyright: reportMissingImports=false
from django.urls import path  # pyright: ignore[reportMissingImports]

from . import views
from . import webhooks

app_name = "accounts"

urlpatterns = [
    path("signup/", views.SignUpView.as_view(), name="signup"),
    path("login/", views.CustomLoginView.as_view(), name="login"),
    path("admin/login/", views.AdminLoginView.as_view(), name="admin_login"),
    path("admin/logout/", views.AdminLogoutView.as_view(), name="admin_logout"),
    path("logout/", views.CustomLogoutView.as_view(), name="logout"),
    # Password reset
    path(
        "password-reset/",
        views.CustomPasswordResetView.as_view(),
        name="password_reset",
    ),
    path(
        "password-reset/done/",
        views.CustomPasswordResetDoneView.as_view(),
        name="password_reset_done",
    ),
    path(
        "password-reset/confirm/<uidb64>/<token>/",
        views.CustomPasswordResetConfirmView.as_view(),
        name="password_reset_confirm",
    ),
    path(
        "password-reset/complete/",
        views.CustomPasswordResetCompleteView.as_view(),
        name="password_reset_complete",
    ),
    # Password change
    path(
        "password-change/",
        views.CustomPasswordChangeView.as_view(),
        name="password_change",
    ),
    path(
        "password-change/done/",
        views.CustomPasswordChangeDoneView.as_view(),
        name="password_change_done",
    ),
    # Profile
    path("profile/", views.ProfileView.as_view(), name="profile"),
    path("profile/edit/", views.ProfileUpdateView.as_view(), name="profile_edit"),
    path(
        "profile/<str:slug>/",
        views.PublicProfileView.as_view(),
        name="public_profile",
    ),
    # Subscription
    path("subscription/", views.subscription_dashboard, name="subscription"),
    path("subscription/plans/", views.subscription_plans, name="subscription_plans"),
    path(
        "subscription/upgrade/",
        views.subscription_upgrade,
        name="subscription_upgrade",
    ),
    path(
        "subscription/upgrade/payment/<int:plan_id>/<str:frequency>/",
        views.subscription_payment,
        name="subscription_payment",
    ),
    path(
        "subscription/payment/success/",
        views.subscription_payment_success,
        name="subscription_payment_success",
    ),
    path(
        "subscription/cancel-pending/",
        views.cancel_pending_upgrade,
        name="cancel_pending_upgrade",
    ),
    path(
        "subscription/payment/stripe/create-intent/",
        views.stripe_create_payment_intent,
        name="stripe_create_payment_intent",
    ),
    path(
        "subscription/payment/stripe/confirm/",
        views.stripe_payment_confirm,
        name="stripe_payment_confirm",
    ),
    path(
        "subscription/payment/paypal/create/",
        views.paypal_create_payment,
        name="paypal_create_payment",
    ),
    path(
        "subscription/payment/paypal/success/",
        views.paypal_payment_success,
        name="paypal_payment_success",
    ),
    path(
        "subscription/payment/paypal/cancel/",
        views.paypal_payment_cancel,
        name="paypal_payment_cancel",
    ),
    # Webhook endpoints
    path(
        "webhooks/stripe/",
        webhooks.stripe_webhook,
        name="stripe_webhook",
    ),
    path(
        "webhooks/paypal/",
        webhooks.paypal_webhook,
        name="paypal_webhook",
    ),
    path(
        "webhooks/test/",
        webhooks.payment_webhook_test,
        name="payment_webhook_test",
    ),
    # Analytics endpoints
    path(
        "admin/analytics/",
        views.admin_payment_analytics,
        name="admin_payment_analytics",
    ),
    path(
        "admin/analytics/api/",
        views.admin_payment_analytics_api,
        name="admin_payment_analytics_api",
    ),
    # Fraud detection endpoints
    path(
        "admin/fraud/",
        views.admin_fraud_detection,
        name="admin_fraud_detection",
    ),
    path(
        "admin/fraud/analysis/",
        views.admin_fraud_analysis,
        name="admin_fraud_analysis",
    ),
    path(
        "subscription/cancel/",
        views.subscription_cancel,
        name="subscription_cancel",
    ),
    # Admin Subscription Management
    path(
        "admin/dashboard/",
        views.admin_dashboard,
        name="admin_dashboard",
    ),
    path(
        "admin/audit-logs/",
        views.admin_audit_logs,
        name="admin_audit_logs",
    ),
    path(
        "admin/revenue-reports/",
        views.admin_revenue_reports,
        name="admin_revenue_reports",
    ),
    path(
        "admin/tax-reports/",
        views.admin_tax_reports,
        name="admin_tax_reports",
    ),
    path(
        "admin/subscriptions/",
        views.admin_subscription_list,
        name="admin_subscription_list",
    ),
    path(
        "admin/subscriptions/<int:subscription_id>/",
        views.admin_subscription_detail,
        name="admin_subscription_detail",
    ),
    path(
        "admin/subscriptions/<int:subscription_id>/edit/",
        views.admin_subscription_edit,
        name="admin_subscription_edit",
    ),
    path(
        "admin/subscriptions/payments/",
        views.admin_payment_list,
        name="admin_payment_list",
    ),
    path(
        "admin/subscriptions/payments/<int:payment_id>/",
        views.admin_payment_detail,
        name="admin_payment_detail",
    ),
    path(
        "admin/subscriptions/payments/<int:payment_id>/approve/",
        views.admin_payment_approve,
        name="admin_payment_approve",
    ),
    path(
        "admin/subscriptions/payments/<int:payment_id>/reject/",
        views.admin_payment_reject,
        name="admin_payment_reject",
    ),
    path(
        "admin/subscriptions/payments/<int:payment_id>/refund/",
        views.admin_payment_refund,
        name="admin_payment_refund",
    ),
    path(
        "admin/subscriptions/payments/bulk-refund/",
        views.admin_bulk_refund,
        name="admin_bulk_refund",
    ),
]
