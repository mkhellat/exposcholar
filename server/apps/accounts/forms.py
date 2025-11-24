#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Form definitions for accounts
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

from django import forms  # pyright: ignore[reportMissingImports]
from django.contrib.auth import get_user_model  # pyright: ignore[reportMissingImports]
from django.contrib.auth.forms import (AuthenticationForm, PasswordChangeForm,  # pyright: ignore[reportMissingImports]
                                       PasswordResetForm, SetPasswordForm,
                                       UserCreationForm)

from .models import (CustomUser, Subscription, SubscriptionPayment,
                     SubscriptionPlan)
from .sanitized_forms import (
    SanitizedCharField, SanitizedEmailField, SanitizedTextField,
    SanitizedDecimalField, SanitizedChoiceField, SanitizedForm, SanitizedModelForm
)
from decimal import Decimal

User = get_user_model()


class CustomUserCreationForm(UserCreationForm):
    email = forms.EmailField(
        widget=forms.EmailInput(
            attrs={"class": "form-control", "placeholder": "Email address"}
        )
    )
    first_name = forms.CharField(
        widget=forms.TextInput(
            attrs={"class": "form-control", "placeholder": "First name"}
        )
    )
    last_name = forms.CharField(
        widget=forms.TextInput(
            attrs={"class": "form-control", "placeholder": "Last name"}
        )
    )
    password1 = forms.CharField(
        label="Password",
        widget=forms.PasswordInput(
            attrs={"class": "form-control", "placeholder": "Password"}
        ),
    )
    password2 = forms.CharField(
        label="Confirm Password",
        widget=forms.PasswordInput(
            attrs={"class": "form-control", "placeholder": "Confirm password"}
        ),
    )

    class Meta:
        model = User
        fields = ("email", "first_name", "last_name", "password1", "password2")


class CustomAuthenticationForm(AuthenticationForm):
    username = forms.EmailField(
        widget=forms.EmailInput(
            attrs={"class": "form-control", "placeholder": "Email address"}
        )
    )
    password = forms.CharField(
        widget=forms.PasswordInput(
            attrs={"class": "form-control", "placeholder": "Password"}
        )
    )


class CustomPasswordResetForm(PasswordResetForm):
    email = forms.EmailField(
        widget=forms.EmailInput(
            attrs={"class": "form-control", "placeholder": "Email address"}
        )
    )


class CustomSetPasswordForm(SetPasswordForm):
    new_password1 = forms.CharField(
        label="New password",
        widget=forms.PasswordInput(
            attrs={"class": "form-control", "placeholder": "New password"}
        ),
    )
    new_password2 = forms.CharField(
        label="Confirm new password",
        widget=forms.PasswordInput(
            attrs={"class": "form-control", "placeholder": "Confirm new password"}
        ),
    )


class CustomPasswordChangeForm(PasswordChangeForm):
    old_password = forms.CharField(
        label="Old password",
        widget=forms.PasswordInput(
            attrs={"class": "form-control", "placeholder": "Old password"}
        ),
    )
    new_password1 = forms.CharField(
        label="New password",
        widget=forms.PasswordInput(
            attrs={"class": "form-control", "placeholder": "New password"}
        ),
    )
    new_password2 = forms.CharField(
        label="Confirm new password",
        widget=forms.PasswordInput(
            attrs={"class": "form-control", "placeholder": "Confirm new password"}
        ),
    )


class ProfileUpdateForm(forms.ModelForm):
    first_name = forms.CharField(
        widget=forms.TextInput(attrs={"class": "form-control"})
    )
    last_name = forms.CharField(widget=forms.TextInput(attrs={"class": "form-control"}))
    bio = forms.CharField(
        required=False,
        widget=forms.Textarea(attrs={"class": "form-control", "rows": 4}),
    )
    profile_picture = forms.ImageField(
        required=False, widget=forms.FileInput(attrs={"class": "form-control"})
    )

    class Meta:
        model = CustomUser
        fields = ["first_name", "last_name", "bio", "profile_picture"]
        widgets = {
            "first_name": forms.TextInput(attrs={"class": "form-control"}),
            "last_name": forms.TextInput(attrs={"class": "form-control"}),
            "bio": forms.Textarea(attrs={"class": "form-control", "rows": 4}),
            "profile_picture": forms.ClearableFileInput(
                attrs={"class": "form-control"}
            ),
        }

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.fields[
            "profile_picture"
        ].help_text = "Upload a square image for best results. It will be cropped to 500x500 pixels."


class SubscriptionUpgradeForm(SanitizedForm):
    plan = forms.ModelChoiceField(
        queryset=SubscriptionPlan.objects.filter(is_active=True),
        empty_label=None,
        widget=forms.RadioSelect(attrs={"class": "form-check-input"}),
    )

    payment_frequency = SanitizedChoiceField(
        choices=Subscription.PAYMENT_FREQUENCY_CHOICES,
        widget=forms.RadioSelect(attrs={"class": "form-check-input"}),
        initial="yearly",
    )

    def __init__(self, *args, **kwargs):
        user = kwargs.pop("user", None)
        super().__init__(*args, **kwargs)

        if user:
            # Exclude user's current plan only if they have an active subscription
            try:
                subscription = user.subscription
                if subscription and subscription.status == 'active':
                    current_plan = subscription.plan
                    self.fields["plan"].queryset = SubscriptionPlan.objects.filter(
                        is_active=True
                    ).exclude(id=current_plan.id)
            except (Subscription.DoesNotExist, AttributeError):
                # Keep all plans if user has no subscription or inactive subscription
                pass

            # Set initial value to user's current payment frequency if they have one
            try:
                self.fields[
                    "payment_frequency"
                ].initial = user.subscription.payment_frequency
            except (Subscription.DoesNotExist, AttributeError):
                pass

    def clean_plan(self):
        """Validate that the selected plan is active and available"""
        plan = self.cleaned_data.get('plan')
        if plan and not plan.is_active:
            raise forms.ValidationError("Selected plan is not available.")
        return plan

    def clean_payment_frequency(self):
        """Validate payment frequency"""
        frequency = self.cleaned_data.get('payment_frequency')
        if frequency not in ['monthly', 'yearly']:
            raise forms.ValidationError("Invalid payment frequency.")
        return frequency


class PaymentMethodForm(forms.Form):
    payment_method = forms.ChoiceField(
        choices=SubscriptionPayment.PAYMENT_METHOD_CHOICES,
        widget=forms.RadioSelect(attrs={"class": "form-check-input"}),
        initial="stripe",
    )


class WireTransferPaymentForm(forms.ModelForm):
    transaction_details = forms.CharField(
        widget=forms.Textarea(attrs={"class": "form-control", "rows": 4}),
        help_text="Please provide details about your wire transfer (date, amount, bank, etc.)",
    )

    reference_number = forms.CharField(
        widget=forms.TextInput(attrs={"class": "form-control"}),
        required=False,
        help_text="If you have a reference/transaction number, please provide it here",
    )

    class Meta:
        model = SubscriptionPayment
        fields = ["transaction_details", "reference_number"]


class StripePaymentForm(forms.Form):
    """Form for Stripe payment processing"""
    pass  # Stripe handles the form via JavaScript


class PayPalPaymentForm(forms.Form):
    """Form for PayPal payment processing"""
    pass  # PayPal handles the form via their SDK


class SubscriptionCancellationForm(forms.Form):
    confirm_cancellation = forms.BooleanField(
        required=True,
        widget=forms.CheckboxInput(attrs={"class": "form-check-input"}),
        label="I understand that cancelling my subscription will downgrade my account at the end of the billing period.",
    )

    feedback = forms.CharField(
        required=False,
        widget=forms.Textarea(attrs={"class": "form-control", "rows": 4}),
        label="Please share your reasons for cancelling (optional)",
    )


class SubscriptionEditForm(SanitizedModelForm):
    """Form for editing subscription details in admin panel"""
    
    class Meta:
        model = Subscription
        fields = [
            'plan',
            'status', 
            'payment_frequency',
            'auto_renew',
            'start_date',
            'end_date'
        ]
        widgets = {
            'plan': forms.Select(attrs={'class': 'form-select'}),
            'status': forms.Select(attrs={'class': 'form-select'}),
            'payment_frequency': forms.Select(attrs={'class': 'form-select'}),
            'auto_renew': forms.CheckboxInput(attrs={'class': 'form-check-input'}),
            'start_date': forms.DateTimeInput(attrs={'class': 'form-control', 'type': 'datetime-local'}),
            'end_date': forms.DateTimeInput(attrs={'class': 'form-control', 'type': 'datetime-local'}),
        }
        labels = {
            'plan': 'Subscription Plan',
            'status': 'Status',
            'payment_frequency': 'Payment Frequency',
            'auto_renew': 'Auto Renew',
            'start_date': 'Start Date',
            'end_date': 'End Date',
        }
        help_texts = {
            'plan': 'Select the subscription plan for this user',
            'status': 'Current status of the subscription',
            'payment_frequency': 'How often the user is billed',
            'auto_renew': 'Whether the subscription automatically renews',
            'start_date': 'When the subscription started',
            'end_date': 'When the subscription expires',
        }

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        # Only show active plans
        self.fields['plan'].queryset = SubscriptionPlan.objects.filter(is_active=True)
        
        # Make certain fields readonly for security
        if self.instance and self.instance.pk:
            # Don't allow changing user or plan for existing subscriptions
            # These should be handled through upgrade flow
            self.fields['plan'].widget.attrs['readonly'] = True
            self.fields['plan'].help_text = "Plan changes should be done through the upgrade process"

    def clean(self):
        cleaned_data = super().clean()
        start_date = cleaned_data.get('start_date')
        end_date = cleaned_data.get('end_date')
        
        if start_date and end_date and end_date <= start_date:
            raise forms.ValidationError("End date must be after start date.")
        
        return cleaned_data


class PendingUpgradeCancellationForm(forms.Form):
    """Form for cancelling a pending subscription upgrade"""
    confirm_cancellation = forms.BooleanField(
        required=True,
        widget=forms.CheckboxInput(attrs={"class": "form-check-input"}),
        label="I understand that cancelling this upgrade request will revert my subscription to the previous plan.",
    )

    reason = forms.ChoiceField(
        choices=[
            ('changed_mind', 'Changed my mind'),
            ('found_alternative', 'Found a better alternative'),
            ('too_expensive', 'Too expensive'),
            ('not_needed', 'Features not needed'),
            ('technical_issues', 'Technical issues'),
            ('other', 'Other'),
        ],
        widget=forms.Select(attrs={"class": "form-control"}),
        label="Reason for cancellation",
        help_text="Help us improve by sharing why you're cancelling"
    )

    feedback = forms.CharField(
        required=False,
        widget=forms.Textarea(attrs={"class": "form-control", "rows": 3}),
        label="Additional feedback (optional)",
        help_text="Any additional comments about your experience"
    )


class RefundForm(SanitizedForm):
    """
    Form for processing refunds
    """
    REFUND_REASON_CHOICES = [
        ('customer_request', 'Customer Request'),
        ('duplicate_payment', 'Duplicate Payment'),
        ('fraudulent_transaction', 'Fraudulent Transaction'),
        ('service_not_provided', 'Service Not Provided'),
        ('billing_error', 'Billing Error'),
        ('product_defect', 'Product Defect'),
        ('subscription_cancellation', 'Subscription Cancellation'),
        ('other', 'Other'),
    ]
    
    refund_amount = SanitizedDecimalField(
        max_digits=8,
        decimal_places=2,
        widget=forms.NumberInput(attrs={
            'class': 'form-control',
            'step': '0.01',
            'min': '0.01'
        }),
        label="Refund Amount",
        help_text="Enter the amount to refund (can be partial)"
    )
    
    refund_reason = SanitizedChoiceField(
        choices=REFUND_REASON_CHOICES,
        widget=forms.Select(attrs={'class': 'form-control'}),
        label="Refund Reason"
    )
    
    refund_notes = SanitizedTextField(
        required=False,
        widget=forms.Textarea(attrs={
            'class': 'form-control',
            'rows': 4,
            'placeholder': 'Additional notes about this refund...'
        }),
        label="Additional Notes",
        help_text="Optional notes for internal reference"
    )
    
    def __init__(self, *args, **kwargs):
        self.payment = kwargs.pop('payment', None)
        super().__init__(*args, **kwargs)
        
        if self.payment:
            # Set max value to remaining refundable amount
            max_amount = self.payment.get_remaining_refundable_amount()
            self.fields['refund_amount'].widget.attrs['max'] = str(max_amount)
            self.fields['refund_amount'].help_text = f"Maximum refundable amount: ${max_amount}"
    
    def clean_refund_amount(self):
        refund_amount = self.cleaned_data.get('refund_amount')
        
        if not self.payment:
            return refund_amount
        
        if refund_amount <= 0:
            raise forms.ValidationError("Refund amount must be greater than 0")
        
        max_refundable = self.payment.get_remaining_refundable_amount()
        if refund_amount > max_refundable:
            raise forms.ValidationError(
                f"Refund amount cannot exceed ${max_refundable} (remaining refundable amount)"
            )
        
        return refund_amount
    
    def clean(self):
        cleaned_data = super().clean()
        
        if not self.payment:
            raise forms.ValidationError("Payment instance is required")
        
        if not self.payment.can_be_refunded():
            raise forms.ValidationError("This payment cannot be refunded")
        
        return cleaned_data


class BulkRefundForm(forms.Form):
    """
    Form for bulk refund operations
    """
    REFUND_REASON_CHOICES = [
        ('customer_request', 'Customer Request'),
        ('duplicate_payment', 'Duplicate Payment'),
        ('fraudulent_transaction', 'Fraudulent Transaction'),
        ('service_not_provided', 'Service Not Provided'),
        ('billing_error', 'Billing Error'),
        ('product_defect', 'Product Defect'),
        ('subscription_cancellation', 'Subscription Cancellation'),
        ('other', 'Other'),
    ]
    
    refund_reason = forms.ChoiceField(
        choices=REFUND_REASON_CHOICES,
        widget=forms.Select(attrs={'class': 'form-control'}),
        label="Refund Reason"
    )
    
    refund_notes = forms.CharField(
        required=False,
        widget=forms.Textarea(attrs={
            'class': 'form-control',
            'rows': 4,
            'placeholder': 'Additional notes about these refunds...'
        }),
        label="Additional Notes",
        help_text="Optional notes for internal reference"
    )
    
    def __init__(self, *args, **kwargs):
        self.payments = kwargs.pop('payments', [])
        super().__init__(*args, **kwargs)
        
        if self.payments:
            total_refundable = sum(p.get_remaining_refundable_amount() for p in self.payments)
            self.fields['refund_notes'].help_text = f"Total refundable amount: ${total_refundable}"
    
    def clean(self):
        cleaned_data = super().clean()
        
        if not self.payments:
            raise forms.ValidationError("No payments selected for refund")
        
        # Check if all payments can be refunded
        non_refundable = [p for p in self.payments if not p.can_be_refunded()]
        if non_refundable:
            raise forms.ValidationError(
                f"Some payments cannot be refunded: {[p.id for p in non_refundable]}"
            )
        
        return cleaned_data
