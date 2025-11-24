#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# View handlers for accounts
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
import logging
from datetime import datetime
from django.contrib import messages  # pyright: ignore[reportMissingImports]
from django.contrib.auth import authenticate, login  # pyright: ignore[reportMissingImports]
from django.contrib.auth.decorators import login_required, user_passes_test  # pyright: ignore[reportMissingImports]
from django.contrib.auth.mixins import LoginRequiredMixin  # pyright: ignore[reportMissingImports]
from django.contrib.auth.views import (LoginView, LogoutView,  # pyright: ignore[reportMissingImports]
                                       PasswordChangeDoneView,
                                       PasswordChangeView,
                                       PasswordResetCompleteView,
                                       PasswordResetConfirmView,
                                       PasswordResetDoneView,
                                       PasswordResetView)
from django.db import transaction  # pyright: ignore[reportMissingImports]
from django.http import Http404, HttpResponseRedirect, JsonResponse  # pyright: ignore[reportMissingImports]
from django.shortcuts import get_object_or_404, redirect, render  # pyright: ignore[reportMissingImports]
from django.urls import reverse_lazy  # pyright: ignore[reportMissingImports]
from django.utils import timezone  # pyright: ignore[reportMissingImports]
from django.views.generic import CreateView, DetailView, ListView, UpdateView  # pyright: ignore[reportMissingImports]

logger = logging.getLogger(__name__)

from .forms import (CustomAuthenticationForm, CustomPasswordChangeForm,
                    CustomPasswordResetForm, CustomSetPasswordForm,
                    CustomUserCreationForm, PaymentMethodForm, ProfileUpdateForm,
                    SubscriptionCancellationForm, SubscriptionEditForm, SubscriptionUpgradeForm,
                    WireTransferPaymentForm, PendingUpgradeCancellationForm)
from .models import (CustomUser, Subscription, SubscriptionPayment,
                     SubscriptionPlan)
from .payment_services import get_payment_service
from .auth_decorators import (
    secure_admin_view, secure_payment_admin_view, secure_analytics_admin_view,
    secure_subscription_admin_view, admin_required, superuser_required, 
    payment_admin_required, analytics_admin_required, subscription_admin_required
)
from .audit_logging import (
    log_payment_created, log_payment_approved, log_payment_rejected, 
    log_payment_refunded, log_subscription_created, log_subscription_updated,
    log_subscription_cancelled, log_admin_login, log_admin_logout,
    log_security_violation, log_webhook_received, log_webhook_processed
)
from django.conf import settings  # pyright: ignore[reportMissingImports]


class SignUpView(CreateView):
    form_class = CustomUserCreationForm
    template_name = "accounts/signup.html"
    success_url = reverse_lazy("accounts:login")

    def form_valid(self, form):
        response = super().form_valid(form)
        messages.success(
            self.request, "Your account has been created! You can now log in."
        )
        return response


class CustomLoginView(LoginView):
    form_class = CustomAuthenticationForm
    template_name = "accounts/login.html"

    def form_valid(self, form):
        # Form is valid, so now the authentication is done and user is about to be logged in
        response = super().form_valid(form)
        # Now the user is logged in and self.request.user is set
        if self.request.user.first_name:
            messages.success(
                self.request, f"Welcome back, {self.request.user.first_name}!"
            )
        else:
            messages.success(self.request, "Welcome back!")
        return response


class AdminLoginView(LoginView):
    """
    Separate admin login view with enhanced security checks.
    Only allows users with admin privileges to log in.
    """
    form_class = CustomAuthenticationForm
    template_name = "accounts/admin_login.html"
    
    def dispatch(self, request, *args, **kwargs):
        # If already logged in as admin, redirect to dashboard
        if request.user.is_authenticated:
            from .auth_decorators import is_admin
            if is_admin(request.user):
                return redirect('accounts:admin_dashboard')
        return super().dispatch(request, *args, **kwargs)
    
    def form_valid(self, form):
        # Authenticate the user
        response = super().form_valid(form)
        
        # Check if user has admin privileges
        from .auth_decorators import is_admin
        if not is_admin(self.request.user):
            # Log out the user immediately if they don't have admin privileges
            from django.contrib.auth import logout
            logout(self.request)
            messages.error(
                self.request,
                "Access denied. This login page is for administrators only."
            )
            logger.warning(
                f"Non-admin user attempted to access admin login: {form.cleaned_data.get('username')}"
            )
            return redirect('accounts:admin_login')
        
        # Log admin login
        log_admin_login(
            self.request.user,
            ip_address=self.request.META.get('REMOTE_ADDR'),
            user_agent=self.request.META.get('HTTP_USER_AGENT')
        )
        
        # Create admin session
        from .session_management import SessionManager
        session_key = self.request.session.session_key
        if session_key:
            SessionManager.create_admin_session(
                session_key,
                self.request.user,
                ip_address=self.request.META.get('REMOTE_ADDR'),
                user_agent=self.request.META.get('HTTP_USER_AGENT')
            )
        
        messages.success(
            self.request,
            f"Admin access granted. Welcome, {self.request.user.get_full_name() or self.request.user.email}!"
        )
        
        # Redirect to home page
        next_url = self.request.GET.get('next', 'website:index')
        return redirect(next_url)


class CustomLogoutView(LogoutView):
    next_page = reverse_lazy("accounts:login")

    def dispatch(self, request, *args, **kwargs):
        messages.info(request, "You have been logged out.")
        return super().dispatch(request, *args, **kwargs)


class AdminLogoutView(LogoutView):
    """
    Admin-specific logout view that redirects to admin login page.
    """
    next_page = reverse_lazy("accounts:admin_login")

    def dispatch(self, request, *args, **kwargs):
        # Log admin logout if user is admin
        if request.user.is_authenticated:
            from .auth_decorators import is_admin
            if is_admin(request.user):
                log_admin_logout(
                    request.user,
                    ip_address=request.META.get('REMOTE_ADDR'),
                    user_agent=request.META.get('HTTP_USER_AGENT')
                )
        messages.info(request, "You have been logged out.")
        return super().dispatch(request, *args, **kwargs)


class CustomPasswordResetView(PasswordResetView):
    form_class = CustomPasswordResetForm
    template_name = "accounts/password_reset.html"
    email_template_name = "accounts/password_reset_email.html"
    subject_template_name = "accounts/password_reset_subject.txt"
    success_url = reverse_lazy("accounts:password_reset_done")


class CustomPasswordResetDoneView(PasswordResetDoneView):
    template_name = "accounts/password_reset_done.html"


class CustomPasswordResetConfirmView(PasswordResetConfirmView):
    form_class = CustomSetPasswordForm
    template_name = "accounts/password_reset_confirm.html"
    success_url = reverse_lazy("accounts:password_reset_complete")


class CustomPasswordResetCompleteView(PasswordResetCompleteView):
    template_name = "accounts/password_reset_complete.html"


class CustomPasswordChangeView(PasswordChangeView):
    form_class = CustomPasswordChangeForm
    template_name = "accounts/password_change.html"
    success_url = reverse_lazy("accounts:password_change_done")


class CustomPasswordChangeDoneView(PasswordChangeDoneView):
    template_name = "accounts/password_change_done.html"


class ProfileView(LoginRequiredMixin, DetailView):
    model = CustomUser
    template_name = "accounts/profile.html"
    context_object_name = "user"

    def get_context_data(self, **kwargs):
        context = super().get_context_data(**kwargs)
        context["meta"] = {
            "title": "Profile",
            "description": "View your profile information",
            "viewport": "width=device-width, initial-scale=1.0",
        }
        return context

    def get_object(self):
        return self.request.user


class PublicProfileView(DetailView):
    model = CustomUser
    template_name = "accounts/public_profile.html"
    context_object_name = "profile_user"
    slug_field = "slug"
    slug_url_kwarg = "slug"

    def get_context_data(self, **kwargs):
        context = super().get_context_data(**kwargs)

        # Add meta information
        context["meta"] = {
            "title": f"{self.object.get_full_name()}'s Profile",
            "description": f"View {self.object.get_full_name()}'s public profile",
            "viewport": "width=device-width, initial-scale=1.0",
        }

        return context


class ProfileUpdateView(LoginRequiredMixin, UpdateView):
    model = CustomUser
    form_class = ProfileUpdateForm
    template_name = "accounts/profile_update.html"
    success_url = reverse_lazy("accounts:profile")

    def get_object(self):
        return self.request.user

    def form_valid(self, form):
        messages.success(self.request, "Your profile has been updated!")
        return super().form_valid(form)


@login_required
def subscription_dashboard(request):
    """
    Display user's current subscription details and usage statistics
    """
    user = request.user

    # Get all subscription plans for display
    subscription_plans = SubscriptionPlan.objects.filter(is_active=True)

    # Get usage statistics
    from apps.exposcholar.models import Booth, Item

    try:
        booth_count = Booth.objects.filter(user=user).count()
    except:
        booth_count = 0

    try:
        item_count = Item.objects.filter(booth__user=user).count()
    except:
        item_count = 0

    # Get user's current plan
    current_plan = user.get_subscription_plan()

    # Check if user has an active subscription
    try:
        subscription = user.subscription
        subscription_active = subscription.is_active()
        remaining_days = (
            (subscription.end_date - timezone.now()).days if subscription_active else 0
        )

        # Get pending payments safely
        try:
            pending_payments = SubscriptionPayment.objects.filter(
                subscription=subscription, status="pending"
            ).order_by("-payment_date")
        except Exception:
            # Handle case where payment records might be missing
            pending_payments = []
    except Subscription.DoesNotExist:
        subscription = None
        subscription_active = False
        remaining_days = 0
        pending_payments = []

    try:
        # Calculate usage percentages
        booth_percentage = (
            (booth_count / current_plan.max_booths * 100)
            if current_plan.max_booths > 0
            else 100
        )
        item_percentage = (
            (item_count / current_plan.max_items * 100)
            if current_plan.max_items > 0
            else 100
        )
    except:
        booth_percentage = 0
        item_percentage = 0

    context = {
        "user": user,
        "subscription_plans": subscription_plans,
        "current_plan": current_plan,
        "subscription": subscription,
        "subscription_active": subscription_active,
        "remaining_days": remaining_days,
        "booth_count": booth_count,
        "item_count": item_count,
        "booth_limit": current_plan.max_booths,
        "item_limit": current_plan.max_items,
        "booth_percentage": booth_percentage,
        "item_percentage": item_percentage,
        "pending_payments": pending_payments,
        "meta": {
            "title": "Subscription Dashboard",
            "description": "Manage your subscription and view usage statistics",
        },
    }

    return render(request, "accounts/subscription_dashboard.html", context)


@login_required
def subscription_plans(request):
    """
    Display available subscription plans for upgrading
    """
    subscription_plans = SubscriptionPlan.objects.filter(is_active=True)
    current_plan = request.user.get_subscription_plan()

    context = {
        "subscription_plans": subscription_plans,
        "current_plan": current_plan,
        "meta": {
            "title": "Subscription Plans",
            "description": "Choose a subscription plan that fits your needs",
        },
    }

    return render(request, "accounts/subscription_plans.html", context)


@login_required
def subscription_upgrade(request):
    """
    Handle subscription upgrade process
    """
    user = request.user

    # Check if user already has a pending payment
    try:
        if (
            user.subscription
            and SubscriptionPayment.objects.filter(
                subscription=user.subscription, status="pending"
            ).exists()
        ):
            messages.warning(
                request,
                "You already have a pending payment. Please wait for approval or contact support.",
            )
            return redirect("accounts:subscription")
    except Subscription.DoesNotExist:
        pass

    if request.method == "POST":
        form = SubscriptionUpgradeForm(request.POST, user=user)
        if form.is_valid():
            plan = form.cleaned_data["plan"]
            payment_frequency = form.cleaned_data["payment_frequency"]

            # Redirect to the payment page
            return redirect(
                "accounts:subscription_payment",
                plan_id=plan.id,
                frequency=payment_frequency,
            )
    else:
        # Pre-select plan if provided in URL
        selected_plan_id = request.GET.get('plan')
        initial_data = {}
        if selected_plan_id:
            try:
                selected_plan = SubscriptionPlan.objects.get(id=selected_plan_id, is_active=True)
                initial_data['plan'] = selected_plan
            except SubscriptionPlan.DoesNotExist:
                pass
        
        form = SubscriptionUpgradeForm(user=user, initial=initial_data)

    context = {
        "form": form,
        "meta": {
            "title": "Upgrade Subscription",
            "description": "Upgrade your subscription to access more features",
        },
    }

    return render(request, "accounts/subscription_upgrade.html", context)


@login_required
def subscription_payment(request, plan_id, frequency):
    """
    Handle subscription payment with multiple payment methods
    """
    
    # Validate frequency parameter
    if frequency not in ['monthly', 'yearly']:
        messages.error(request, "Invalid payment frequency.")
        return redirect("accounts:subscription_plans")
    
    # Get the plan with additional validation
    try:
        plan = SubscriptionPlan.objects.get(id=plan_id, is_active=True)
    except SubscriptionPlan.DoesNotExist:
        messages.error(request, "Selected plan is not available.")
        return redirect("accounts:subscription_plans")
    
    user = request.user
    
    # Validate that user is not already on this plan (only if active)
    try:
        if (user.subscription and 
            user.subscription.plan == plan and 
            user.subscription.status == 'active'):
            messages.warning(request, "You are already subscribed to this plan.")
            return redirect("accounts:subscription")
    except Subscription.DoesNotExist:
        pass

    # Determine the price based on frequency (server-side validation)
    if frequency == "monthly":
        amount = plan.price_monthly
    else:
        amount = plan.price_yearly

    # Check if user already has a pending payment
    try:
        if (
            user.subscription
            and SubscriptionPayment.objects.filter(
                subscription=user.subscription, status="pending"
            ).exists()
        ):
            messages.warning(
                request,
                "You already have a pending payment. Please wait for approval or contact support.",
            )
            return redirect("accounts:subscription")
    except Subscription.DoesNotExist:
        pass

    # Use atomic transaction for subscription creation/update
    with transaction.atomic():
        try:
            subscription = user.subscription
            # Update existing subscription with pending status
            subscription.plan = plan
            subscription.status = "pending"
            subscription.payment_frequency = frequency
            subscription.start_date = timezone.now()
            subscription.end_date = timezone.now() + (
                timezone.timedelta(days=30)
                if frequency == "monthly"
                else timezone.timedelta(days=365)
            )
            subscription.save()
        except Subscription.DoesNotExist:
            # Create a new subscription with pending status if user doesn't have one
            subscription = Subscription.objects.create(
                user=user,
                plan=plan,
                status="pending",
                payment_frequency=frequency,
                start_date=timezone.now(),
                end_date=timezone.now()
                + (
                    timezone.timedelta(days=30)
                    if frequency == "monthly"
                    else timezone.timedelta(days=365)
                ),
            )

    if request.method == "POST":
        payment_method = request.POST.get('payment_method', 'stripe')
        
        if payment_method == 'wire_transfer':
            return handle_wire_transfer_payment(request, subscription, amount)
        elif payment_method == 'stripe':
            return handle_stripe_payment(request, subscription, amount, frequency)
        elif payment_method == 'paypal':
            return handle_paypal_payment(request, subscription, amount, frequency)
        else:
            messages.error(request, "Invalid payment method selected.")
    
    # Determine available payment methods based on amount
    if amount >= 1000:  # High-value transaction
        available_methods = ['stripe', 'wire_transfer']
    else:
        available_methods = ['stripe', 'paypal', 'wire_transfer']
    
    bank_details = {
        "bank_name": "Your Company Bank",
        "account_number": "XXXXXXXXXX",
        "routing_number": "XXXXXXXXX",
        "swift_code": "XXXXXXXX",
        "account_name": "Your Company Name",
        "reference": f"SUB-{user.id}-{plan.id}",
    }

    context = {
        "plan": plan,
        "frequency": frequency,
        "amount": amount,
        "available_methods": available_methods,
        "bank_details": bank_details,
        "stripe_publishable_key": getattr(settings, 'STRIPE_PUBLISHABLE_KEY', ''),
        "paypal_client_id": getattr(settings, 'PAYPAL_CLIENT_ID', ''),
        "meta": {
            "title": "Subscription Payment",
            "description": "Complete your subscription payment",
        },
    }

    return render(request, "accounts/subscription_payment.html", context)


def handle_wire_transfer_payment(request, subscription, amount):
    """Handle wire transfer payment processing"""
    form = WireTransferPaymentForm(request.POST)
    if form.is_valid():
        # Use atomic transaction for payment creation
        with transaction.atomic():
            payment = form.save(commit=False)
            payment.subscription = subscription
            payment.amount = amount
            payment.payment_method = 'wire_transfer'
            payment.status = "pending"
            payment.save()

        return redirect("accounts:subscription_payment_success")
    else:
        messages.error(request, "Please provide valid wire transfer details.")
        return redirect("accounts:subscription_payment", 
                       plan_id=subscription.plan.id, 
                       frequency=subscription.payment_frequency)


def handle_stripe_payment(request, subscription, amount, frequency):
    """Handle Stripe payment processing"""
    try:
        payment_service = get_payment_service('stripe')
        result = payment_service.create_payment_intent(subscription, amount, frequency)
        
        if result['success']:
            return JsonResponse({
                'success': True,
                'client_secret': result['client_secret'],
                'payment_id': result['payment_id'],
            })
        else:
            return JsonResponse({
                'success': False,
                'error': result['error'],
            }, status=400)
    except Exception as e:
        return JsonResponse({
            'success': False,
            'error': str(e),
        }, status=500)


def handle_paypal_payment(request, subscription, amount, frequency):
    """Handle PayPal payment processing"""
    try:
        payment_service = get_payment_service('paypal')
        result = payment_service.create_payment(subscription, amount, frequency)
        
        if result['success']:
            return redirect(result['approval_url'])
        else:
            messages.error(request, f"PayPal payment failed: {result['error']}")
            return redirect("accounts:subscription_payment", 
                           plan_id=subscription.plan.id, 
                           frequency=subscription.payment_frequency)
    except Exception as e:
        messages.error(request, f"Payment processing error: {str(e)}")
        return redirect("accounts:subscription_payment", 
                       plan_id=subscription.plan.id, 
                       frequency=subscription.payment_frequency)


@login_required
def stripe_create_payment_intent(request):
    """Create Stripe payment intent for subscription payment"""
    if request.method == 'POST':
        # Input validation and sanitization
        plan_id = request.POST.get('plan_id', '').strip()
        frequency = request.POST.get('frequency', '').strip()
        
        # Validate required fields
        if not plan_id or not frequency:
            return JsonResponse({
                'success': False,
                'error': 'Missing required fields: plan_id and frequency'
            }, status=400)
        
        # Validate frequency
        if frequency not in ['monthly', 'yearly']:
            return JsonResponse({
                'success': False,
                'error': 'Invalid frequency. Must be monthly or yearly'
            }, status=400)
        
        # Validate plan_id is numeric
        try:
            plan_id = int(plan_id)
        except (ValueError, TypeError):
            return JsonResponse({
                'success': False,
                'error': 'Invalid plan ID format'
            }, status=400)
        
        try:
            plan = SubscriptionPlan.objects.get(id=plan_id, is_active=True)
            user = request.user
            
            # Security: Check if user already has an active subscription to prevent race conditions
            if user.has_active_subscription():
                return JsonResponse({
                    'success': False,
                    'error': 'User already has an active subscription'
                }, status=400)
            
            # Use atomic transaction to prevent race conditions
            with transaction.atomic():
                # Get or create subscription
                try:
                    subscription = user.subscription
                    # Check if subscription is already pending
                    if subscription.status == "pending":
                        return JsonResponse({
                            'success': False,
                            'error': 'Payment already in progress'
                        }, status=400)
                    
                    subscription.plan = plan
                    subscription.status = "pending"
                    subscription.payment_frequency = frequency
                    subscription.start_date = timezone.now()
                    subscription.end_date = timezone.now() + (
                        timezone.timedelta(days=30) if frequency == "monthly" 
                        else timezone.timedelta(days=365)
                    )
                    subscription.save()
                except Subscription.DoesNotExist:
                    subscription = Subscription.objects.create(
                        user=user,
                        plan=plan,
                        status="pending",
                        payment_frequency=frequency,
                        start_date=timezone.now(),
                        end_date=timezone.now() + (
                            timezone.timedelta(days=30) if frequency == "monthly" 
                            else timezone.timedelta(days=365)
                        ),
                    )
            
            # Determine amount
            amount = plan.price_monthly if frequency == "monthly" else plan.price_yearly
            
            # Create payment intent
            payment_service = get_payment_service('stripe')
            result = payment_service.create_payment_intent(subscription, amount, frequency)
            
            if result['success']:
                # Log payment creation
                payment = result.get('payment')
                if payment:
                    log_payment_created(
                        payment,
                        user,
                        ip_address=request.META.get('REMOTE_ADDR'),
                        user_agent=request.META.get('HTTP_USER_AGENT'),
                        session_key=request.session.session_key,
                        action="Stripe Payment Intent Created",
                        description=f"Stripe payment intent created for {plan.name} plan"
                    )
                    
                    # Send payment confirmation email
                    from .email_automation import EmailAutomation
                    EmailAutomation.send_payment_confirmation(payment, user)
                
                return JsonResponse({
                    'success': True,
                    'client_secret': result['client_secret'],
                    'payment_id': result['payment_id'],
                })
            else:
                return JsonResponse({
                    'success': False,
                    'error': result['error'],
                }, status=400)
                
        except SubscriptionPlan.DoesNotExist:
            return JsonResponse({
                'success': False,
                'error': 'Plan not found',
            }, status=404)
        except Exception as e:
            # Security: Don't expose internal error details
            logger.error(f"Error creating Stripe payment intent: {e}")
            return JsonResponse({
                'success': False,
                'error': 'Payment processing failed. Please try again.',
            }, status=500)
    
    return JsonResponse({
        'success': False,
        'error': 'Invalid request method',
    }, status=405)


@login_required
def stripe_payment_confirm(request):
    """Confirm Stripe payment completion"""
    if request.method == 'POST':
        # Input validation and sanitization
        payment_intent_id = request.POST.get('payment_intent_id', '').strip()
        
        # Validate required fields
        if not payment_intent_id:
            return JsonResponse({
                'success': False,
                'error': 'Missing payment intent ID'
            }, status=400)
        
        try:
            payment_service = get_payment_service('stripe')
            result = payment_service.confirm_payment(payment_intent_id)
            
            if result['success']:
                messages.success(request, "Payment completed successfully!")
                return redirect("accounts:subscription")
            else:
                messages.error(request, f"Payment failed: {result['error']}")
                return redirect("accounts:subscription")
        except Exception as e:
            # Security: Don't expose internal error details
            logger.error(f"Error confirming Stripe payment: {e}")
            messages.error(request, "Payment confirmation failed. Please try again.")
            return redirect("accounts:subscription")
    
    return redirect("accounts:subscription")


@login_required
def paypal_create_payment(request):
    """Create PayPal payment for subscription payment"""
    if request.method == 'POST':
        # Input validation and sanitization
        plan_id = request.POST.get('plan_id', '').strip()
        frequency = request.POST.get('frequency', '').strip()
        
        # Validate required fields
        if not plan_id or not frequency:
            return JsonResponse({
                'success': False,
                'error': 'Missing required fields: plan_id and frequency'
            }, status=400)
        
        # Validate frequency
        if frequency not in ['monthly', 'yearly']:
            return JsonResponse({
                'success': False,
                'error': 'Invalid frequency. Must be monthly or yearly'
            }, status=400)
        
        # Validate plan_id is numeric
        try:
            plan_id = int(plan_id)
        except (ValueError, TypeError):
            return JsonResponse({
                'success': False,
                'error': 'Invalid plan ID format'
            }, status=400)
        
        try:
            plan = SubscriptionPlan.objects.get(id=plan_id, is_active=True)
            user = request.user
            
            # Security: Check if user already has an active subscription to prevent race conditions
            if user.has_active_subscription():
                return JsonResponse({
                    'success': False,
                    'error': 'User already has an active subscription'
                }, status=400)
            
            # Use atomic transaction to prevent race conditions
            with transaction.atomic():
                # Get or create subscription
                try:
                    subscription = user.subscription
                    # Check if subscription is already pending
                    if subscription.status == "pending":
                        return JsonResponse({
                            'success': False,
                            'error': 'Payment already in progress'
                        }, status=400)
                    
                    subscription.plan = plan
                    subscription.status = "pending"
                    subscription.payment_frequency = frequency
                    subscription.start_date = timezone.now()
                    subscription.end_date = timezone.now() + (
                        timezone.timedelta(days=30) if frequency == "monthly" 
                        else timezone.timedelta(days=365)
                    )
                    subscription.save()
                except Subscription.DoesNotExist:
                    subscription = Subscription.objects.create(
                        user=user,
                        plan=plan,
                        status="pending",
                        payment_frequency=frequency,
                        start_date=timezone.now(),
                        end_date=timezone.now() + (
                            timezone.timedelta(days=30) if frequency == "monthly" 
                            else timezone.timedelta(days=365)
                        ),
                    )
            
            # Determine amount
            amount = plan.price_monthly if frequency == "monthly" else plan.price_yearly
            
            # Create PayPal payment
            payment_service = get_payment_service('paypal')
            result = payment_service.create_payment(subscription, amount, frequency)
            
            if result['success']:
                # Log payment creation
                payment = result.get('payment')
                if payment:
                    log_payment_created(
                        payment,
                        user,
                        ip_address=request.META.get('REMOTE_ADDR'),
                        user_agent=request.META.get('HTTP_USER_AGENT'),
                        session_key=request.session.session_key,
                        action="PayPal Payment Created",
                        description=f"PayPal payment created for {plan.name} plan"
                    )
                    
                    # Send payment confirmation email
                    from .email_automation import EmailAutomation
                    EmailAutomation.send_payment_confirmation(payment, user)
                
                return JsonResponse({
                    'success': True,
                    'order_id': result['payment_id'],
                    'approval_url': result['approval_url'],
                })
            else:
                return JsonResponse({
                    'success': False,
                    'error': result['error'],
                }, status=400)
                
        except SubscriptionPlan.DoesNotExist:
            return JsonResponse({
                'success': False,
                'error': 'Plan not found',
            }, status=404)
        except Exception as e:
            # Security: Don't expose internal error details
            logger.error(f"Error creating PayPal payment: {e}")
            return JsonResponse({
                'success': False,
                'error': 'Payment processing failed. Please try again.',
            }, status=500)
    
    return JsonResponse({
        'success': False,
        'error': 'Invalid request method',
    }, status=405)


@login_required
def paypal_payment_success(request):
    """Handle PayPal payment success"""
    # Input validation and sanitization
    payment_id = request.GET.get('paymentId', '').strip()
    payer_id = request.GET.get('PayerID', '').strip()
    
    # Validate required parameters
    if not payment_id or not payer_id:
        messages.error(request, "Invalid payment parameters.")
        return redirect("accounts:subscription")
    
    try:
        payment_service = get_payment_service('paypal')
        result = payment_service.execute_payment(payment_id, payer_id)
        
        if result['success']:
            messages.success(request, "Payment completed successfully!")
            return redirect("accounts:subscription")
        else:
            messages.error(request, "Payment failed. Please try again.")
            return redirect("accounts:subscription")
    except Exception as e:
        # Security: Don't expose internal error details
        logger.error(f"Error executing PayPal payment: {e}")
        messages.error(request, "Payment processing failed. Please try again.")
        return redirect("accounts:subscription")


@login_required
def paypal_payment_cancel(request):
    """Handle PayPal payment cancellation"""
    messages.info(request, "Payment was cancelled.")
    return redirect("accounts:subscription")


@login_required
def subscription_payment_success(request):
    """
    Display payment success message and next steps
    """
    context = {
        "meta": {
            "title": "Payment Submitted",
            "description": "Your payment has been submitted and is pending approval",
        },
    }

    return render(request, "accounts/subscription_payment_success.html", context)


@login_required
def subscription_cancel(request):
    """
    Handle subscription cancellation
    """
    user = request.user

    try:
        subscription = user.subscription
        if subscription.status != "active":
            messages.warning(
                request, "You don't have an active subscription to cancel."
            )
            return redirect("accounts:subscription")
    except Subscription.DoesNotExist:
        messages.warning(request, "You don't have an subscription to cancel.")
        return redirect("accounts:subscription")

    if request.method == "POST":
        form = SubscriptionCancellationForm(request.POST)
        if form.is_valid():
            # Cancel the subscription, but keep it active until the end date
            subscription.auto_renew = False
            subscription.save()

            messages.success(
                request,
                "Your subscription has been cancelled. You will have access until the end of your current billing period.",
            )
            return redirect("accounts:subscription")
    else:
        form = SubscriptionCancellationForm()

    context = {
        "form": form,
        "subscription": subscription,
        "meta": {
            "title": "Cancel Subscription",
            "description": "Cancel your current subscription plan",
        },
    }

    return render(request, "accounts/subscription_cancel.html", context)


@login_required
def cancel_pending_upgrade(request):
    """
    Cancel a pending subscription upgrade
    """
    user = request.user

    try:
        subscription = user.subscription
        if not subscription.is_pending():
            messages.warning(
                request, "You don't have a pending subscription upgrade to cancel."
            )
            return redirect("accounts:subscription")
    except Subscription.DoesNotExist:
        messages.warning(request, "You don't have a subscription to cancel.")
        return redirect("accounts:subscription")

    if request.method == "POST":
        form = PendingUpgradeCancellationForm(request.POST)
        if form.is_valid():
            # Cancel the pending upgrade
            if subscription.cancel_pending_upgrade():
                # Log the cancellation reason for analytics
                reason = form.cleaned_data.get('reason')
                feedback = form.cleaned_data.get('feedback', '')
                
                logger.info(f"User {user.id} cancelled pending upgrade. Reason: {reason}, Feedback: {feedback}")
                
                messages.success(
                    request,
                    "Your subscription upgrade request has been cancelled. Your subscription remains unchanged.",
                )
                return redirect("accounts:subscription")
            else:
                messages.error(request, "Failed to cancel the upgrade request. Please try again.")
    else:
        form = PendingUpgradeCancellationForm()

    context = {
        "form": form,
        "subscription": subscription,
        "meta": {
            "title": "Cancel Upgrade Request",
            "description": "Cancel your pending subscription upgrade",
        },
    }

    return render(request, "accounts/cancel_pending_upgrade.html", context)


# Admin subscription management views
def is_superuser(user):
    return user.is_superuser


@secure_subscription_admin_view("subscription_list_access")
def admin_subscription_list(request):
    """
    Admin view to list all subscriptions
    """
    subscriptions = Subscription.objects.all().order_by("-start_date")

    # Get pending payments for quick access
    pending_payments = SubscriptionPayment.objects.filter(status="pending").order_by(
        "-payment_date"
    )

    # Calculate subscription statistics
    all_subscriptions = Subscription.objects.all()
    subscription_stats = {
        "total": all_subscriptions.count(),
        "active": all_subscriptions.filter(status="active").count(),
        "pending": all_subscriptions.filter(status="pending").count(),
        "cancelled": all_subscriptions.filter(status="cancelled").count(),
        "expired": all_subscriptions.filter(status="expired").count(),
    }

    context = {
        "subscriptions": subscriptions,
        "pending_payments": pending_payments,
        "subscription_stats": subscription_stats,
        "meta": {
            "title": "Admin - Subscriptions",
            "description": "Manage user subscriptions",
        },
    }

    return render(request, "accounts/admin/subscription_list.html", context)


@secure_subscription_admin_view("subscription_detail_access")
def admin_subscription_detail(request, subscription_id):
    """
    Admin view to see details of a specific subscription
    """
    try:
        subscription = get_object_or_404(Subscription, id=subscription_id)

        # Get payment history for this subscription
        payments = SubscriptionPayment.objects.filter(
            subscription=subscription
        ).order_by("-payment_date")

        # Get usage statistics
        from apps.exposcholar.models import Booth, Item

        try:
            booth_count = Booth.objects.filter(user=subscription.user).count()
        except:
            booth_count = 0

        try:
            item_count = Item.objects.filter(booth__user=subscription.user).count()
        except:
            item_count = 0

        # Calculate percentages for usage bars
        booth_percentage = (
            (booth_count / subscription.plan.max_booths * 100)
            if subscription.plan.max_booths > 0
            else 100
        )
        item_percentage = (
            (item_count / subscription.plan.max_items * 100)
            if subscription.plan.max_items > 0
            else 100
        )

        context = {
            "subscription": subscription,
            "payments": payments,
            "user_stats": {
                "booth_count": booth_count,
                "item_count": item_count,
                "booth_limit": subscription.plan.max_booths,
                "item_limit": subscription.plan.max_items,
                "booth_percentage": booth_percentage,
                "item_percentage": item_percentage,
            },
            "meta": {
                "title": f"Subscription #{subscription.id} Details",
                "description": "View subscription details",
            },
        }

        return render(request, "accounts/admin/subscription_detail.html", context)
    except Exception as e:
        messages.error(request, f"Error viewing subscription: {str(e)}")
        return redirect("accounts:admin_subscription_list")


@secure_subscription_admin_view("subscription_edit_access")
def admin_subscription_edit(request, subscription_id):
    """
    Admin view to edit a specific subscription
    """
    try:
        subscription = get_object_or_404(Subscription, id=subscription_id)
        
        if request.method == "POST":
            form = SubscriptionEditForm(request.POST, instance=subscription)
            if form.is_valid():
                # Log the changes before saving
                old_status = subscription.status
                old_plan = subscription.plan.name
                old_end_date = subscription.end_date
                
                subscription = form.save()
                
                # Log the changes
                changes = []
                if old_status != subscription.status:
                    changes.append(f"Status: {old_status} → {subscription.status}")
                if old_plan != subscription.plan.name:
                    changes.append(f"Plan: {old_plan} → {subscription.plan.name}")
                if old_end_date != subscription.end_date:
                    changes.append(f"End date: {old_end_date} → {subscription.end_date}")
                
                if changes:
                    from .audit_logging import log_subscription_event
                    log_subscription_event(
                        subscription=subscription,
                        event_type="admin_edit",
                        action="subscription_updated",
                        description=f"Subscription edited by admin: {', '.join(changes)}",
                        metadata={'changes': changes, 'edited_by': request.user.email}
                    )
                
                messages.success(request, "Subscription updated successfully.")
                return redirect("accounts:admin_subscription_detail", subscription_id=subscription.id)
        else:
            form = SubscriptionEditForm(instance=subscription)
        
        context = {
            "subscription": subscription,
            "form": form,
            "meta": {
                "title": f"Edit Subscription #{subscription.id}",
                "description": "Edit subscription details",
            },
        }
        
        return render(request, "accounts/admin/subscription_edit.html", context)
    except Exception as e:
        messages.error(request, f"Error editing subscription: {str(e)}")
        return redirect("accounts:admin_subscription_list")


@secure_admin_view("payment_list_access")
def admin_payment_list(request):
    """
    Admin view to list all payments with filtering
    """
    status_filter = request.GET.get("status", "")

    payments = SubscriptionPayment.objects.all().order_by("-payment_date")

    if status_filter:
        payments = payments.filter(status=status_filter)

    # Calculate payment statistics
    all_payments = SubscriptionPayment.objects.all()
    payment_stats = {
        "total": all_payments.count(),
        "pending": all_payments.filter(status="pending").count(),
        "approved": all_payments.filter(status="approved").count(),
        "rejected": all_payments.filter(status="rejected").count(),
    }

    context = {
        "payments": payments,
        "status_filter": status_filter,
        "payment_stats": payment_stats,
        "meta": {
            "title": "Admin - Subscription Payments",
            "description": "Manage subscription payments",
        },
    }

    return render(request, "accounts/admin/payment_list.html", context)


@secure_admin_view("payment_detail_access")
def admin_payment_detail(request, payment_id):
    """
    Admin view to see details of a specific payment
    """
    payment = get_object_or_404(SubscriptionPayment, id=payment_id)

    context = {
        "payment": payment,
        "meta": {
            "title": f"Payment #{payment.id} Details",
            "description": "View payment details",
        },
    }

    return render(request, "accounts/admin/payment_detail.html", context)


@secure_payment_admin_view("payment_approval")
def admin_payment_approve(request, payment_id):
    """
    Admin view to approve a payment
    """
    payment = get_object_or_404(SubscriptionPayment, id=payment_id)

    if payment.status != "pending":
        messages.warning(request, "This payment is not pending approval.")
        return redirect("accounts:admin_payment_detail", payment_id=payment.id)

    payment.approve_payment(verified_by=request.user)
    messages.success(request, f"Payment #{payment.id} has been approved.")
    
    # Log the payment approval
    log_payment_approved(
        payment,
        request.user,
        ip_address=request.META.get('REMOTE_ADDR'),
        user_agent=request.META.get('HTTP_USER_AGENT'),
        session_key=request.session.session_key,
        action="Payment Approved",
        description=f"Admin {request.user.email} approved payment #{payment.id}"
    )
    
    # Send email notification to user
    from .email_utils import send_payment_approval_notification
    send_payment_approval_notification(payment)

    return redirect("accounts:admin_payment_list")


@secure_payment_admin_view("payment_rejection")
def admin_payment_reject(request, payment_id):
    """
    Admin view to reject a payment
    """
    payment = get_object_or_404(SubscriptionPayment, id=payment_id)

    if payment.status != "pending":
        messages.warning(request, "This payment is not pending approval.")
        return redirect("accounts:admin_payment_detail", payment_id=payment.id)

    if request.method == "POST":
        notes = request.POST.get("rejection_notes", "")
        payment.reject_payment(verified_by=request.user, notes=notes)
        messages.success(request, f"Payment #{payment.id} has been rejected.")
        
        # Log the payment rejection
        log_payment_rejected(
            payment,
            request.user,
            reason=notes,
            ip_address=request.META.get('REMOTE_ADDR'),
            user_agent=request.META.get('HTTP_USER_AGENT'),
            session_key=request.session.session_key,
            action="Payment Rejected",
            description=f"Admin {request.user.email} rejected payment #{payment.id}"
        )
        
        # Send email notification to user
        from .email_utils import send_payment_rejection_notification
        send_payment_rejection_notification(payment, notes)
        
        return redirect("accounts:admin_payment_list")

    context = {
        "payment": payment,
        "meta": {
            "title": f"Reject Payment #{payment.id}",
            "description": "Provide reason for payment rejection",
        },
    }

    return render(request, "accounts/admin/payment_reject.html", context)


@secure_admin_view("audit_logs_access")
def admin_audit_logs(request):
    """Admin view for audit logs and system activity"""
    from .audit_logging import AuditLog
    from django.core.paginator import Paginator
    from django.db.models import Q
    
    # Get filter parameters
    event_type = request.GET.get('event_type', '')
    severity = request.GET.get('severity', '')
    user_email = request.GET.get('user_email', '')
    date_from = request.GET.get('date_from', '')
    date_to = request.GET.get('date_to', '')
    
    # Build query
    query = Q()
    
    if event_type:
        query &= Q(event_type=event_type)
    
    if severity:
        query &= Q(severity=severity)
    
    if user_email:
        query &= Q(user_email__icontains=user_email)
    
    if date_from:
        query &= Q(timestamp__date__gte=date_from)
    
    if date_to:
        query &= Q(timestamp__date__lte=date_to)
    
    # Get audit logs
    audit_logs = AuditLog.objects.filter(query).order_by('-timestamp')
    
    # Pagination
    paginator = Paginator(audit_logs, 50)
    page_number = request.GET.get('page')
    page_obj = paginator.get_page(page_number)
    
    # Get statistics
    total_logs = AuditLog.objects.count()
    critical_logs = AuditLog.objects.filter(severity='critical').count()
    high_logs = AuditLog.objects.filter(severity='high').count()
    medium_logs = AuditLog.objects.filter(severity='medium').count()
    low_logs = AuditLog.objects.filter(severity='low').count()
    
    # Get recent events
    recent_events = AuditLog.objects.order_by('-timestamp')[:10]
    
    context = {
        'page_obj': page_obj,
        'audit_logs': page_obj,
        'total_logs': total_logs,
        'critical_logs': critical_logs,
        'high_logs': high_logs,
        'medium_logs': medium_logs,
        'low_logs': low_logs,
        'recent_events': recent_events,
        'event_types': AuditLog.EVENT_TYPES,
        'severity_levels': AuditLog.SEVERITY_LEVELS,
        'filters': {
            'event_type': event_type,
            'severity': severity,
            'user_email': user_email,
            'date_from': date_from,
            'date_to': date_to,
        },
        'meta': {
            'title': 'Audit Logs',
            'description': 'System audit logs and activity tracking',
        },
    }
    
    return render(request, "accounts/admin/audit_logs.html", context)


@secure_admin_view("admin_dashboard_access")
def admin_dashboard(request):
    """
    Comprehensive admin dashboard showing subscriptions and payments
    """
    # Log admin dashboard access
    log_admin_login(
        request.user,
        ip_address=request.META.get('REMOTE_ADDR'),
        user_agent=request.META.get('HTTP_USER_AGENT')
    )
    
    # Create admin session if not exists
    from .session_management import SessionManager
    if request.session.session_key:
        SessionManager.create_admin_session(
            request.session.session_key,
            request.user,
            ip_address=request.META.get('REMOTE_ADDR'),
            user_agent=request.META.get('HTTP_USER_AGENT')
        )
    
    # Get all subscriptions
    subscriptions = Subscription.objects.all().order_by("-start_date")

    # Get recent payments with status filtering
    status_filter = request.GET.get("status", "")

    # Get payment statistics
    total_payments = SubscriptionPayment.objects.count()
    pending_count = SubscriptionPayment.objects.filter(status="pending").count()
    approved_count = SubscriptionPayment.objects.filter(status="approved").count()
    rejected_count = SubscriptionPayment.objects.filter(status="rejected").count()

    # Get recent payments (limited to last 10)
    recent_payments = SubscriptionPayment.objects.all().order_by("-payment_date")[:10]

    # Get pending payments that need attention
    pending_payments = SubscriptionPayment.objects.filter(status="pending").order_by(
        "-payment_date"
    )

    # Get subscription statistics
    active_subs = Subscription.objects.filter(status="active").count()
    pending_subs = Subscription.objects.filter(status="pending").count()
    cancelled_subs = Subscription.objects.filter(status="cancelled").count()
    expired_subs = Subscription.objects.filter(status="expired").count()

    # Get plan distribution
    from django.db.models import Count  # pyright: ignore[reportMissingImports]

    plan_distribution = (
        Subscription.objects.values("plan__name")
        .annotate(count=Count("id"))
        .order_by("-count")
    )

    context = {
        "subscriptions": subscriptions,
        "pending_payments": pending_payments,
        "recent_payments": recent_payments,
        "status_filter": status_filter,
        "payment_stats": {
            "total": total_payments,
            "pending": pending_count,
            "approved": approved_count,
            "rejected": rejected_count,
        },
        "subscription_stats": {
            "active": active_subs,
            "pending": pending_subs,
            "cancelled": cancelled_subs,
            "expired": expired_subs,
        },
        "plan_distribution": plan_distribution,
        "meta": {
            "title": "Admin Dashboard",
            "description": "Comprehensive subscription and payment management",
        },
    }

    return render(request, "accounts/admin/dashboard.html", context)


@secure_analytics_admin_view("payment_analytics_access")
def admin_payment_analytics(request):
    """Admin view for payment analytics and reporting"""
    from .analytics import PaymentAnalytics
    import json
    from decimal import Decimal
    
    # Custom JSON encoder for Decimal, date objects, and QuerySets
    class DecimalEncoder(json.JSONEncoder):
        def default(self, obj):
            if isinstance(obj, Decimal):
                return float(obj)
            elif hasattr(obj, 'isoformat'):  # datetime, date objects
                return obj.isoformat()
            elif hasattr(obj, 'model'):  # Django QuerySet
                return list(obj)
            elif hasattr(obj, '__iter__') and not isinstance(obj, (str, bytes)):  # Other iterables
                return list(obj)
            return super().default(obj)
    
    # Get date range from request
    start_date = request.GET.get('start_date')
    end_date = request.GET.get('end_date')
    
    if start_date:
        start_date = timezone.make_aware(datetime.strptime(start_date, '%Y-%m-%d'))
    if end_date:
        end_date = timezone.make_aware(datetime.strptime(end_date, '%Y-%m-%d'))
    
    # Get comprehensive analytics report
    analytics_report = PaymentAnalytics.get_comprehensive_report(start_date, end_date)
    
    context = {
        "analytics": analytics_report,
        "analytics_json": json.dumps(analytics_report, cls=DecimalEncoder),
        "meta": {
            "title": "Payment Analytics",
            "description": "Comprehensive payment analytics and reporting",
        },
    }
    
    return render(request, "accounts/admin/payment_analytics.html", context)


@secure_analytics_admin_view("payment_analytics_api_access")
def admin_payment_analytics_api(request):
    """API endpoint for payment analytics data"""
    from .analytics import PaymentAnalytics
    import json
    from decimal import Decimal
    
    # Custom JSON encoder for Decimal and date objects
    class DecimalEncoder(json.JSONEncoder):
        def default(self, obj):
            if isinstance(obj, Decimal):
                return float(obj)
            elif hasattr(obj, 'isoformat'):  # datetime, date objects
                return obj.isoformat()
            return super().default(obj)
    
    # Get date range from request
    start_date = request.GET.get('start_date')
    end_date = request.GET.get('end_date')
    
    if start_date:
        start_date = timezone.make_aware(datetime.strptime(start_date, '%Y-%m-%d'))
    if end_date:
        end_date = timezone.make_aware(datetime.strptime(end_date, '%Y-%m-%d'))
    
    # Get specific analytics data based on request
    analytics_type = request.GET.get('type', 'summary')
    
    if analytics_type == 'summary':
        data = PaymentAnalytics.get_payment_summary(start_date, end_date)
    elif analytics_type == 'methods':
        data = PaymentAnalytics.get_payment_method_breakdown(start_date, end_date)
    elif analytics_type == 'plans':
        data = PaymentAnalytics.get_subscription_plan_breakdown(start_date, end_date)
    elif analytics_type == 'trends':
        data = PaymentAnalytics.get_daily_payment_trends(30)
    elif analytics_type == 'success_rates':
        data = PaymentAnalytics.get_payment_success_rates(start_date, end_date)
    elif analytics_type == 'revenue':
        data = PaymentAnalytics.get_revenue_metrics(start_date, end_date)
    elif analytics_type == 'subscriptions':
        data = PaymentAnalytics.get_subscription_metrics()
    elif analytics_type == 'customers':
        data = PaymentAnalytics.get_top_customers()
    elif analytics_type == 'failures':
        data = PaymentAnalytics.get_payment_failure_analysis(start_date, end_date)
    else:
        data = PaymentAnalytics.get_comprehensive_report(start_date, end_date)
    
    return JsonResponse(data, encoder=DecimalEncoder)


@secure_analytics_admin_view("fraud_detection_access")
def admin_fraud_detection(request):
    """Admin view for fraud detection and monitoring"""
    from .fraud_detection import FraudDetection
    
    # Get fraud statistics
    fraud_stats = FraudDetection.get_fraud_statistics(30)
    
    # Get recent high-risk payments (placeholder)
    recent_risky_payments = []
    
    context = {
        "fraud_stats": fraud_stats,
        "recent_risky_payments": recent_risky_payments,
        "meta": {
            "title": "Fraud Detection",
            "description": "Fraud detection and prevention monitoring",
        },
    }
    
    return render(request, "accounts/admin/fraud_detection.html", context)


@secure_analytics_admin_view("fraud_analysis_access")
def admin_fraud_analysis(request):
    """API endpoint for fraud analysis"""
    from .fraud_detection import FraudDetection
    
    user_email = request.GET.get('user_email')
    if not user_email:
        return JsonResponse({'error': 'User email required'}, status=400)
    
    # Analyze payment patterns for the user
    patterns = FraudDetection.analyze_payment_patterns(user_email, 30)
    
    return JsonResponse(patterns)


@secure_payment_admin_view("payment_refund")
def admin_payment_refund(request, payment_id):
    """
    Admin view to process a refund for a payment
    """
    payment = get_object_or_404(SubscriptionPayment, id=payment_id)
    
    if not payment.can_be_refunded():
        messages.error(request, "This payment cannot be refunded.")
        return redirect("accounts:admin_payment_detail", payment_id=payment.id)
    
    if request.method == 'POST':
        from .forms import RefundForm
        form = RefundForm(request.POST, payment=payment)
        
        if form.is_valid():
            try:
                with transaction.atomic():
                    refund_amount = form.cleaned_data['refund_amount']
                    refund_reason = form.cleaned_data['refund_reason']
                    refund_notes = form.cleaned_data.get('refund_notes', '')
                    
                    # Process refund through payment gateway if it's an online payment
                    gateway_refund_id = None
                    if payment.is_online_payment():
                        gateway_refund_id = process_gateway_refund(payment, refund_amount)
                    
                    # Process refund in our system
                    result = payment.process_refund(
                        amount=refund_amount,
                        reason=f"{refund_reason}: {refund_notes}" if refund_notes else refund_reason,
                        processed_by=request.user,
                        gateway_refund_id=gateway_refund_id
                    )
                    
                    if result['success']:
                        messages.success(
                            request, 
                            f"Refund of ${refund_amount} processed successfully. "
                            f"{'Full refund' if result['is_full_refund'] else 'Partial refund'} completed."
                        )
                        
                        # Log the refund (already logged in payment.process_refund)
                        # Additional admin action logging
                        log_admin_login(
                            request.user,
                            ip_address=request.META.get('REMOTE_ADDR'),
                            user_agent=request.META.get('HTTP_USER_AGENT'),
                            session_key=request.session.session_key,
                            action="Payment Refund Processed",
                            description=f"Admin {request.user.email} processed refund for payment #{payment.id}"
                        )
                        
                        # Send email notification to user
                        from .email_utils import send_refund_notification
                        send_refund_notification(payment, refund_amount, result['is_full_refund'])
                        
                        return redirect("accounts:admin_payment_detail", payment_id=payment.id)
                    else:
                        messages.error(request, "Failed to process refund.")
                        
            except Exception as e:
                messages.error(request, f"Error processing refund: {str(e)}")
    else:
        from .forms import RefundForm
        form = RefundForm(payment=payment)
    
    context = {
        "payment": payment,
        "form": form,
        "meta": {
            "title": f"Refund Payment #{payment.id}",
            "description": "Process refund for payment",
        },
    }
    
    return render(request, "accounts/admin/payment_refund.html", context)


@secure_payment_admin_view("bulk_payment_refund")
def admin_bulk_refund(request):
    """
    Admin view to process bulk refunds
    """
    if request.method == 'POST':
        payment_ids = request.POST.getlist('payment_ids')
        if not payment_ids:
            messages.error(request, "No payments selected for refund.")
            return redirect("accounts:admin_payment_list")
        
        payments = SubscriptionPayment.objects.filter(
            id__in=payment_ids,
            status__in=['completed', 'approved']
        )
        
        if not payments.exists():
            messages.error(request, "No valid payments found for refund.")
            return redirect("accounts:admin_payment_list")
        
        from .forms import BulkRefundForm
        form = BulkRefundForm(request.POST, payments=payments)
        
        if form.is_valid():
            try:
                with transaction.atomic():
                    refund_reason = form.cleaned_data['refund_reason']
                    refund_notes = form.cleaned_data.get('refund_notes', '')
                    
                    successful_refunds = 0
                    failed_refunds = 0
                    
                    for payment in payments:
                        try:
                            # Process full refund for each payment
                            refund_amount = payment.get_remaining_refundable_amount()
                            
                            # Process refund through payment gateway if it's an online payment
                            gateway_refund_id = None
                            if payment.is_online_payment():
                                gateway_refund_id = process_gateway_refund(payment, refund_amount)
                            
                            # Process refund in our system
                            result = payment.process_refund(
                                amount=refund_amount,
                                reason=f"{refund_reason}: {refund_notes}" if refund_notes else refund_reason,
                                processed_by=request.user,
                                gateway_refund_id=gateway_refund_id
                            )
                            
                            if result['success']:
                                successful_refunds += 1
                            else:
                                failed_refunds += 1
                                
                        except Exception as e:
                            failed_refunds += 1
                            logger.error(f"Failed to refund payment {payment.id}: {str(e)}")
                    
                    if successful_refunds > 0:
                        messages.success(
                            request, 
                            f"Successfully processed {successful_refunds} refunds. "
                            f"{failed_refunds} refunds failed."
                        )
                    else:
                        messages.error(request, "All refunds failed to process.")
                    
                    return redirect("accounts:admin_payment_list")
                    
            except Exception as e:
                messages.error(request, f"Error processing bulk refunds: {str(e)}")
    else:
        messages.error(request, "Invalid request method.")
        return redirect("accounts:admin_payment_list")


def process_gateway_refund(payment, refund_amount):
    """
    Process refund through the appropriate payment gateway
    """
    try:
        if payment.payment_method == 'stripe' and payment.payment_intent_id:
            import stripe
            stripe.api_key = settings.STRIPE_SECRET_KEY
            
            # Create refund
            refund = stripe.Refund.create(
                payment_intent=payment.payment_intent_id,
                amount=int(refund_amount * 100),  # Convert to cents
                reason='requested_by_customer'
            )
            return refund.id
            
        elif payment.payment_method == 'paypal' and payment.paypal_payment_id:
            import paypalrestsdk
            paypalrestsdk.configure({
                "mode": settings.PAYPAL_MODE,
                "client_id": settings.PAYPAL_CLIENT_ID,
                "client_secret": settings.PAYPAL_CLIENT_SECRET
            })
            
            # Create refund
            refund = paypalrestsdk.Refund({
                "amount": {
                    "total": str(refund_amount),
                    "currency": "USD"
                }
            })
            
            if refund.create(payment.paypal_payment_id):
                return refund.id
            else:
                raise Exception(f"PayPal refund failed: {refund.error}")
        
        elif payment.payment_method == 'wire_transfer':
            # Wire transfer refunds are manual - no gateway processing needed
            return f"manual_refund_{payment.id}_{timezone.now().timestamp()}"
        
        return None
        
    except Exception as e:
        logger.error(f"Gateway refund failed for payment {payment.id}: {str(e)}")
        raise e


@secure_analytics_admin_view("revenue_reports_access")
def admin_revenue_reports_ajax(request):
    """AJAX endpoint for revenue reports data"""
    try:
        from .analytics import PaymentAnalytics
        from django.db.models import Sum, Count, Avg
        from django.utils import timezone
        from datetime import timedelta, datetime
        import json
        from decimal import Decimal
        
        # Custom JSON encoder for Decimal and date objects
        class DecimalEncoder(json.JSONEncoder):
            def default(self, obj):
                if isinstance(obj, Decimal):
                    return float(obj)
                elif hasattr(obj, 'isoformat'):  # datetime, date objects
                    return obj.isoformat()
                return super().default(obj)
        
        # Get date range from request
        date_from = request.GET.get('date_from', '')
        date_to = request.GET.get('date_to', '')
        
        # Default to current month if no dates provided
        if not date_from or not date_to:
            now = timezone.now()
            date_from = now.replace(day=1, hour=0, minute=0, second=0, microsecond=0)
            date_to = now
        else:
            date_from = timezone.make_aware(datetime.strptime(date_from, '%Y-%m-%d'))
            date_to = timezone.make_aware(datetime.strptime(date_to, '%Y-%m-%d'))
        
        # Initialize analytics
        analytics = PaymentAnalytics()
        
        # Get comprehensive revenue data
        revenue_data = analytics.get_revenue_analytics(date_from, date_to)
        
        # Get monthly trends for the last 12 months
        monthly_trends = analytics.get_monthly_revenue_trends()
        
        # Get revenue by subscription plan
        plan_revenue = analytics.get_revenue_by_plan()
        
        # Get top performing customers
        top_customers = analytics.get_top_customers(limit=10)
        
        # Calculate key metrics
        total_revenue = revenue_data.get('total_revenue', 0)
        total_payments = revenue_data.get('total_payments', 0)
        average_payment = revenue_data.get('average_payment', 0)
        growth_rate = revenue_data.get('growth_rate', 0)
        
        # Get payment method breakdown
        payment_methods = analytics.get_payment_method_breakdown()
        
        # Get subscription plan distribution
        subscription_plans = analytics.get_subscription_plan_breakdown()
        
        # Get daily revenue trends for the selected period
        daily_trends = analytics.get_daily_revenue_trends(date_from, date_to)
        
        # Return JSON data
        data = {
            'revenue_data': revenue_data,
            'monthly_trends': monthly_trends,
            'plan_revenue': plan_revenue,
            'top_customers': top_customers,
            'payment_methods': payment_methods,
            'subscription_plans': subscription_plans,
            'daily_trends': daily_trends,
            'total_revenue': total_revenue,
            'total_payments': total_payments,
            'average_payment': average_payment,
            'growth_rate': growth_rate if isinstance(growth_rate, (int, float)) else str(growth_rate),
            'date_from': date_from.strftime('%Y-%m-%d'),
            'date_to': date_to.strftime('%Y-%m-%d'),
        }
        return JsonResponse(data, encoder=DecimalEncoder)
        
    except Exception as e:
        import traceback
        logger.error(f"Error in admin_revenue_reports_ajax: {str(e)}")
        logger.error(f"Traceback: {traceback.format_exc()}")
        return JsonResponse({'error': str(e), 'traceback': traceback.format_exc()}, status=500)


@secure_analytics_admin_view("revenue_reports_access")
def admin_revenue_reports(request):
    """Admin view for comprehensive revenue reports and analytics"""
    from .analytics import PaymentAnalytics
    from django.db.models import Sum, Count, Avg
    from django.utils import timezone
    from datetime import timedelta, datetime
    import json
    from decimal import Decimal
    
    # Custom JSON encoder for Decimal, date objects, and QuerySets
    class DecimalEncoder(json.JSONEncoder):
        def default(self, obj):
            if isinstance(obj, Decimal):
                return float(obj)
            elif hasattr(obj, 'isoformat'):  # datetime, date objects
                return obj.isoformat()
            elif hasattr(obj, 'model'):  # Django QuerySet
                return list(obj)
            elif hasattr(obj, '__iter__') and not isinstance(obj, (str, bytes)):  # Other iterables
                return list(obj)
            return super().default(obj)
    
    # Get date range from request
    date_from = request.GET.get('date_from', '')
    date_to = request.GET.get('date_to', '')
    
    # Default to current month if no dates provided
    if not date_from or not date_to:
        now = timezone.now()
        date_from = now.replace(day=1, hour=0, minute=0, second=0, microsecond=0)
        date_to = now
    else:
        date_from = timezone.make_aware(datetime.strptime(date_from, '%Y-%m-%d'))
        date_to = timezone.make_aware(datetime.strptime(date_to, '%Y-%m-%d'))
    
    # Initialize analytics
    analytics = PaymentAnalytics()
    
    # Get comprehensive revenue data
    revenue_data = analytics.get_revenue_analytics(date_from, date_to)
    
    # Get monthly trends for the last 12 months
    monthly_trends = analytics.get_monthly_revenue_trends()
    
    # Get revenue by subscription plan
    plan_revenue = analytics.get_revenue_by_plan()
    
    # Get top performing customers
    top_customers = analytics.get_top_customers(limit=10)
    
    # Calculate key metrics
    total_revenue = revenue_data.get('total_revenue', 0)
    total_payments = revenue_data.get('total_payments', 0)
    average_payment = revenue_data.get('average_payment', 0)
    growth_rate = revenue_data.get('growth_rate', 0)
    
    # Get payment method breakdown
    payment_methods = analytics.get_payment_method_breakdown()
    
    # Get subscription plan distribution
    subscription_plans = analytics.get_subscription_plan_breakdown()
    
    # Get daily revenue trends for the selected period
    daily_trends = analytics.get_daily_revenue_trends(date_from, date_to)
    
    # Pass all data directly to template (no AJAX needed)
    context = {
        'revenue_data': revenue_data,
        'monthly_trends': json.dumps(monthly_trends, cls=DecimalEncoder),
        'plan_revenue': plan_revenue,  # Don't JSON serialize - template needs actual objects
        'plan_revenue_json': json.dumps(plan_revenue, cls=DecimalEncoder),  # JSON for JavaScript charts
        'top_customers': top_customers,  # Don't JSON serialize - template needs actual objects
        'payment_methods': json.dumps(payment_methods, cls=DecimalEncoder),
        'subscription_plans': json.dumps(subscription_plans, cls=DecimalEncoder),
        'daily_trends': json.dumps(daily_trends, cls=DecimalEncoder),
        'total_revenue': total_revenue,
        'total_payments': total_payments,
        'average_payment': average_payment,
        'growth_rate': growth_rate if isinstance(growth_rate, (int, float)) else str(growth_rate),
        'date_from': date_from.strftime('%Y-%m-%d'),
        'date_to': date_to.strftime('%Y-%m-%d'),
        'meta': {
            'title': 'Revenue Reports',
            'description': 'Comprehensive revenue analytics and financial reporting',
        },
    }
    
    return render(request, "accounts/admin/revenue_reports.html", context)


@secure_analytics_admin_view("tax_reports_access")
def admin_tax_reports(request):
    """Admin view for tax reports and compliance"""
    from .analytics import PaymentAnalytics
    from django.db.models import Sum, Count
    from django.utils import timezone
    from datetime import timedelta, datetime
    from decimal import Decimal
    import json
    
    # Get date range from request
    date_from = request.GET.get('date_from', '')
    date_to = request.GET.get('date_to', '')
    
    # Default to current year if no dates provided
    if not date_from or not date_to:
        now = timezone.now()
        date_from = now.replace(month=1, day=1, hour=0, minute=0, second=0, microsecond=0)
        date_to = now
    else:
        date_from = timezone.make_aware(datetime.strptime(date_from, '%Y-%m-%d'))
        date_to = timezone.make_aware(datetime.strptime(date_to, '%Y-%m-%d'))
    
    # Initialize analytics
    analytics = PaymentAnalytics()
    
    # Get tax-related data
    tax_data = analytics.get_tax_analytics(date_from, date_to)
    
    # Get monthly tax breakdown
    monthly_tax = analytics.get_monthly_tax_breakdown()
    
    # Get tax by country/region
    country_tax = analytics.get_tax_by_country()
    
    # Get tax-exempt transactions
    tax_exempt = analytics.get_tax_exempt_transactions()
    
    # Calculate key metrics
    total_tax_collected = tax_data.get('total_tax_collected', 0)
    total_taxable_revenue = tax_data.get('total_taxable_revenue', 0)
    average_tax_rate = tax_data.get('average_tax_rate', 0)
    tax_exempt_amount = tax_data.get('tax_exempt_amount', 0)
    
    # Get quarterly tax summary
    quarterly_summary = analytics.get_quarterly_tax_summary()
    
    # Get tax compliance status
    compliance_status = analytics.get_tax_compliance_status()
    
    # Custom JSON encoder for Decimal, date objects, and QuerySets
    class DecimalEncoder(json.JSONEncoder):
        def default(self, obj):
            if isinstance(obj, Decimal):
                return float(obj)
            elif hasattr(obj, 'isoformat'):  # datetime, date objects
                return obj.isoformat()
            elif hasattr(obj, 'model'):  # Django QuerySet
                return list(obj)
            elif hasattr(obj, '__iter__') and not isinstance(obj, (str, bytes)):  # Other iterables
                return list(obj)
            return super().default(obj)
    
    context = {
        'tax_data': tax_data,
        'monthly_tax': monthly_tax,
        'monthly_tax_json': json.dumps(monthly_tax, cls=DecimalEncoder),  # JSON for JavaScript charts
        'country_tax': country_tax,
        'country_tax_json': json.dumps(country_tax, cls=DecimalEncoder),  # JSON for JavaScript charts
        'tax_exempt': tax_exempt,
        'quarterly_summary': quarterly_summary,
        'compliance_status': compliance_status,
        'total_tax_collected': total_tax_collected,
        'total_taxable_revenue': total_taxable_revenue,
        'average_tax_rate': average_tax_rate,
        'tax_exempt_amount': tax_exempt_amount,
        'date_from': date_from.strftime('%Y-%m-%d'),
        'date_to': date_to.strftime('%Y-%m-%d'),
        'meta': {
            'title': 'Tax Reports',
            'description': 'Tax compliance and reporting dashboard',
        },
    }
    
    return render(request, "accounts/admin/tax_reports.html", context)
