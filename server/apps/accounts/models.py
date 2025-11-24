#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Data models for accounts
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

import re

# pyright: reportMissingImports=false
from django.contrib.auth.models import AbstractUser, BaseUserManager  # pyright: ignore[reportMissingImports]
from django.db import models  # pyright: ignore[reportMissingImports]
from django.utils import timezone  # pyright: ignore[reportMissingImports]
from django.utils.text import slugify  # pyright: ignore[reportMissingImports]
from django.utils.translation import gettext_lazy as _  # pyright: ignore[reportMissingImports]
from imagekit.models import ProcessedImageField  # pyright: ignore[reportMissingImports]
from imagekit.processors import ResizeToFill  # pyright: ignore[reportMissingImports]

# Ensure auxiliary models (e.g., AuditLog) are registered with Django's app registry
# so that migrate/test commands create their tables even though they live outside
# this module.
from .audit_logging import AuditLog  # noqa: F401  (re-exported for ORM registration)


class CustomUserManager(BaseUserManager):
    """
    Custom user manager for email-based authentication instead of username.
    """

    def create_user(self, email, password=None, **extra_fields):
        if not email:
            raise ValueError("The Email field must be set")
        email = self.normalize_email(email)
        user = self.model(email=email, **extra_fields)
        user.set_password(password)
        user.save(using=self._db)
        return user

    def create_superuser(self, email, password=None, **extra_fields):
        extra_fields.setdefault("is_staff", True)
        extra_fields.setdefault("is_superuser", True)
        extra_fields.setdefault("is_active", True)

        if extra_fields.get("is_staff") is not True:
            raise ValueError("Superuser must have is_staff=True.")
        if extra_fields.get("is_superuser") is not True:
            raise ValueError("Superuser must have is_superuser=True.")

        return self.create_user(email, password, **extra_fields)


class SubscriptionPlan(models.Model):
    """
    Model for defining subscription plans and their quotas
    """

    name = models.CharField(max_length=50)
    description = models.TextField()
    price_monthly = models.DecimalField(max_digits=6, decimal_places=2)
    price_yearly = models.DecimalField(max_digits=6, decimal_places=2)
    max_booths = models.PositiveIntegerField()
    max_items = models.PositiveIntegerField()
    is_active = models.BooleanField(default=True)

    def __str__(self):
        return self.name


class Subscription(models.Model):
    """
    Model for tracking user subscriptions
    """

    PAYMENT_FREQUENCY_CHOICES = [
        ("monthly", "Monthly"),
        ("yearly", "Yearly"),
    ]

    STATUS_CHOICES = [
        ("active", "Active"),
        ("cancelled", "Cancelled"),
        ("expired", "Expired"),
        ("trial", "Trial"),
        ("pending", "Pending"),  # Added for pending wire transfer verification
        ("cancelled_pending", "Cancelled Pending"),  # User cancelled pending upgrade
    ]

    user = models.OneToOneField(
        "CustomUser", on_delete=models.CASCADE, related_name="subscription"
    )
    plan = models.ForeignKey(SubscriptionPlan, on_delete=models.PROTECT)
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default="active")
    payment_frequency = models.CharField(
        max_length=10, choices=PAYMENT_FREQUENCY_CHOICES, default="yearly"
    )
    start_date = models.DateTimeField(default=timezone.now)
    end_date = models.DateTimeField()
    auto_renew = models.BooleanField(default=True)

    def __str__(self):
        return f"{self.user.email} - {self.plan.name} ({self.status})"

    def save(self, *args, **kwargs):
        if not self.end_date:
            # Set end date based on payment frequency
            if self.payment_frequency == "monthly":
                self.end_date = self.start_date + timezone.timedelta(days=30)
            else:  # yearly
                self.end_date = self.start_date + timezone.timedelta(days=365)
        super().save(*args, **kwargs)

    def is_active(self):
        """Check if subscription is active based on status and date"""
        return self.status == "active" and self.end_date > timezone.now()
    
    def is_expired(self):
        """Check if subscription has expired"""
        return self.end_date <= timezone.now()
    
    def mark_expired(self):
        """Mark subscription as expired"""
        if self.status == "active" and self.is_expired():
            self.status = "expired"
            self.save()
            return True
        return False
    
    def is_pending(self):
        """Check if subscription is pending upgrade"""
        return self.status == "pending"
    
    def can_cancel_pending(self):
        """Check if pending subscription can be cancelled"""
        return self.status == "pending"
    
    def cancel_pending_upgrade(self):
        """Cancel a pending subscription upgrade"""
        if self.can_cancel_pending():
            self.status = "cancelled_pending"
            self.save()
            
            # Log the cancellation
            from .audit_logging import log_subscription_updated
            log_subscription_updated(
                self, 
                self.user,
                action="Cancel Pending Upgrade",
                description=f"User cancelled pending upgrade to {self.plan.name} plan"
            )
            
            return True
        return False

    def get_remaining_booths(self):
        from apps.exposcholar.models import Booth

        used_booths = Booth.objects.filter(user=self.user).count()
        
        # Check if plan has unlimited booths (999999999 indicates unlimited)
        if self.plan.max_booths >= 999999999:
            return float('inf')  # Unlimited
        
        return self.plan.max_booths - used_booths

    def get_remaining_items(self):
        from apps.exposcholar.models import Item

        used_items = Item.objects.filter(booth__user=self.user).count()
        
        # Check if plan has unlimited items (999999999 indicates unlimited)
        if self.plan.max_items >= 999999999:
            return float('inf')  # Unlimited
        
        return self.plan.max_items - used_items

    def can_create_booth(self):
        """Check if user can create a new booth based on subscription quota"""
        if not self.user.has_active_subscription():
            # Users without active subscription get Free plan limits
            free_plan = SubscriptionPlan.objects.get(name="Free")
            from apps.exposcholar.models import Booth
            used_booths = Booth.objects.filter(user=self.user).count()
            return used_booths < free_plan.max_booths
        
        # Check quota for active subscription
        return self.get_remaining_booths() > 0

    def can_create_item(self):
        """Check if user can create a new item based on subscription quota"""
        if not self.user.has_active_subscription():
            # Users without active subscription get Free plan limits
            free_plan = SubscriptionPlan.objects.get(name="Free")
            from apps.exposcholar.models import Item
            used_items = Item.objects.filter(booth__user=self.user).count()
            return used_items < free_plan.max_items
        
        # Check quota for active subscription
        return self.get_remaining_items() > 0


class SubscriptionPayment(models.Model):
    """
    Model for tracking subscription payments via multiple payment methods
    """

    PAYMENT_METHOD_CHOICES = [
        ("stripe", "Credit Card (Stripe)"),
        ("paypal", "PayPal"),
        ("wire_transfer", "Wire Transfer"),
    ]

    STATUS_CHOICES = [
        ("pending", "Pending Verification"),
        ("approved", "Approved"),
        ("rejected", "Rejected"),
        ("completed", "Completed"),
        ("failed", "Failed"),
        ("refunded", "Refunded"),
    ]

    subscription = models.ForeignKey(
        Subscription, on_delete=models.CASCADE, related_name="payments"
    )
    amount = models.DecimalField(max_digits=8, decimal_places=2)
    payment_date = models.DateTimeField(default=timezone.now)
    payment_method = models.CharField(max_length=20, choices=PAYMENT_METHOD_CHOICES, default="wire_transfer")
    
    # Wire transfer fields
    reference_number = models.CharField(max_length=100, blank=True)
    transaction_details = models.TextField(
        blank=True, help_text="Details provided by the user about the wire transfer"
    )
    
    # Online payment fields
    payment_intent_id = models.CharField(max_length=200, blank=True, help_text="Stripe Payment Intent ID")
    paypal_payment_id = models.CharField(max_length=200, blank=True, help_text="PayPal Payment ID")
    transaction_id = models.CharField(max_length=200, blank=True, help_text="External transaction ID")
    
    # Admin fields
    admin_notes = models.TextField(
        blank=True, help_text="Notes by admin during verification"
    )
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default="pending")
    verification_date = models.DateTimeField(null=True, blank=True)
    verified_by = models.ForeignKey(
        "CustomUser",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="verified_payments",
    )
    
    # Refund fields
    refund_amount = models.DecimalField(
        max_digits=8, decimal_places=2, null=True, blank=True,
        help_text="Amount refunded (can be partial)"
    )
    refund_date = models.DateTimeField(null=True, blank=True)
    refund_reason = models.TextField(
        blank=True, help_text="Reason for refund"
    )
    refund_processed_by = models.ForeignKey(
        "CustomUser",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="refunded_payments",
    )
    refund_gateway_id = models.CharField(
        max_length=200, blank=True,
        help_text="Gateway refund ID (Stripe refund ID, PayPal refund ID, etc.)"
    )

    def __str__(self):
        return f"Payment {self.id} - {self.subscription.user.email} - {self.status}"

    def approve_payment(self, verified_by):
        """Approve payment and activate the subscription"""
        self.status = "approved"
        self.verification_date = timezone.now()
        self.verified_by = verified_by
        self.save()

        # Activate the subscription
        subscription = self.subscription
        subscription.status = "active"
        subscription.save()

    def reject_payment(self, verified_by, notes=None):
        """Reject payment"""
        self.status = "rejected"
        self.verification_date = timezone.now()
        self.verified_by = verified_by
        if notes:
            self.admin_notes = notes
        self.save()

    def complete_payment(self, transaction_id=None):
        """Mark payment as completed (for online payments)"""
        self.status = "completed"
        self.verification_date = timezone.now()
        if transaction_id:
            self.transaction_id = transaction_id
        self.save()

        # Activate the subscription
        subscription = self.subscription
        subscription.status = "active"
        subscription.save()

    def fail_payment(self, reason=None):
        """Mark payment as failed"""
        self.status = "failed"
        self.verification_date = timezone.now()
        if reason:
            self.admin_notes = reason
        self.save()

    def is_online_payment(self):
        """Check if this is an online payment (Stripe or PayPal)"""
        return self.payment_method in ['stripe', 'paypal']

    def is_wire_transfer(self):
        """Check if this is a wire transfer payment"""
        return self.payment_method == 'wire_transfer'
    
    def can_be_refunded(self):
        """Check if this payment can be refunded"""
        return self.status in ['completed', 'approved'] and not self.is_refunded()
    
    def is_refunded(self):
        """Check if this payment has been refunded"""
        return self.status == 'refunded' or self.refund_amount is not None
    
    def is_partial_refund(self):
        """Check if this is a partial refund"""
        return (self.refund_amount is not None and 
                self.refund_amount < self.amount and 
                self.refund_amount > 0)
    
    def is_full_refund(self):
        """Check if this is a full refund"""
        return (self.refund_amount is not None and 
                self.refund_amount == self.amount)
    
    def get_remaining_refundable_amount(self):
        """Get the remaining amount that can be refunded"""
        if not self.can_be_refunded():
            return 0
        if self.refund_amount is None:
            return self.amount
        return self.amount - self.refund_amount
    
    def process_refund(self, amount, reason, processed_by, gateway_refund_id=None):
        """Process a refund for this payment"""
        if not self.can_be_refunded():
            raise ValueError("Payment cannot be refunded")
        
        if amount > self.get_remaining_refundable_amount():
            raise ValueError("Refund amount exceeds remaining refundable amount")
        
        # Update refund fields
        self.refund_amount = amount
        self.refund_date = timezone.now()
        self.refund_reason = reason
        self.refund_processed_by = processed_by
        if gateway_refund_id:
            self.refund_gateway_id = gateway_refund_id
        
        # Update status based on refund amount
        if amount == self.amount:
            self.status = 'refunded'
            # Deactivate subscription if it was active
            if self.subscription.status == 'active':
                self.subscription.status = 'cancelled'
                self.subscription.save()
        else:
            # Partial refund - keep payment as completed but track refund
            pass
        
        self.save()
        
        # Log the refund
        from .audit_logging import log_payment_refunded
        log_payment_refunded(
            self,
            processed_by,
            refund_amount=amount,
            metadata={
                'refund_reason': reason,
                'gateway_refund_id': gateway_refund_id,
                'refund_type': 'full' if amount == self.amount else 'partial'
            }
        )
        
        return {
            'success': True,
            'refund_amount': amount,
            'remaining_amount': self.get_remaining_refundable_amount(),
            'is_full_refund': amount == self.amount
        }


class CustomUser(AbstractUser):
    """
    Custom user model that extends Django's AbstractUser.
    Uses email for authentication instead of username.
    Allows for easy addition of custom fields in the future.
    """

    # Required fields
    first_name = models.CharField(max_length=30)
    last_name = models.CharField(max_length=30)

    # Additional fields
    bio = models.TextField(blank=True, null=True)
    profile_picture = ProcessedImageField(
        upload_to="profile_pictures/",
        processors=[ResizeToFill(500, 500)],  # Crop and resize to 500x500
        format="JPEG",  # Save as JPEG
        options={"quality": 85},  # Set JPEG quality
        blank=True,
        null=True,
    )
    email = models.EmailField(unique=True, db_index=True)
    USERNAME_FIELD = "email"
    REQUIRED_FIELDS = ["first_name", "last_name"]

    username = None  # Remove username since email is used instead

    objects = CustomUserManager()

    def __str__(self):
        return self.get_full_name()

    def get_full_name(self):
        return f"{self.first_name} {self.last_name}"

    def get_short_name(self):
        return self.first_name

    def has_active_subscription(self):
        """Check if user has an active subscription"""
        try:
            # Check if subscription exists and is active
            if self.subscription.is_active():
                return True
            
            # If subscription is expired, mark it as such
            if self.subscription.is_expired() and self.subscription.status == "active":
                self.subscription.mark_expired()
            
            return False

        except Subscription.DoesNotExist:
            return False

    def get_subscription_plan(self):
        """
        Returns the user's subscription plan.
        If the user has an active subscription, returns that plan.
        Otherwise returns the Free plan.
        """
        try:
            # First check for active subscription
            if (
                self.subscription.status == "active"
                and self.subscription.end_date > timezone.now()
            ):
                return self.subscription.plan

            # Even if not active yet, still show the plan for pending subscriptions
            # This ensures users can see their pending upgrade immediately
            if self.subscription.status == "pending":
                return self.subscription.plan

        except Subscription.DoesNotExist:
            pass

        # Return free plan if no active or pending subscription
        return SubscriptionPlan.objects.get(name="Free")

    def can_create_booth(self):
        """Check if user can create a new booth based on subscription quota"""
        if not self.has_active_subscription():
            # Users without active subscription get Free plan limits
            free_plan = SubscriptionPlan.objects.get(name="Free")
            from apps.exposcholar.models import Booth
            used_booths = Booth.objects.filter(user=self).count()
            return used_booths < free_plan.max_booths
        
        # Check quota for active subscription
        return self.subscription.get_remaining_booths() > 0

    def can_create_item(self):
        """Check if user can create a new item based on subscription quota"""
        if not self.has_active_subscription():
            # Users without active subscription get Free plan limits
            free_plan = SubscriptionPlan.objects.get(name="Free")
            from apps.exposcholar.models import Item
            used_items = Item.objects.filter(booth__user=self).count()
            return used_items < free_plan.max_items
        
        # Check quota for active subscription
        return self.subscription.get_remaining_items() > 0

    class Meta:
        """
        Meta class for CustomUser model with custom permissions
        """
        permissions = [
            # Payment management permissions
            ("can_manage_payments", "Can manage payment operations"),
            ("can_approve_payments", "Can approve pending payments"),
            ("can_reject_payments", "Can reject pending payments"),
            ("can_process_refunds", "Can process payment refunds"),
            ("can_view_payment_details", "Can view detailed payment information"),
            
            # Analytics and reporting permissions
            ("can_view_payment_analytics", "Can view payment analytics and reports"),
            ("can_view_fraud_detection", "Can access fraud detection monitoring"),
            ("can_export_payment_data", "Can export payment data and reports"),
            
            # Subscription management permissions
            ("can_manage_subscriptions", "Can manage user subscriptions"),
            ("can_modify_subscription_plans", "Can modify subscription plan details"),
            ("can_view_subscription_analytics", "Can view subscription analytics"),
            
            # System administration permissions
            ("can_access_admin_dashboard", "Can access admin dashboard"),
            ("can_manage_user_accounts", "Can manage user accounts"),
            ("can_view_system_logs", "Can view system and audit logs"),
        ]
