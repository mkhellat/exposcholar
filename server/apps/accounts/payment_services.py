#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Payment Services module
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
Payment processing services for Stripe and PayPal integration
"""
try:
    import stripe  # pyright: ignore[reportMissingImports]
except ImportError:
    stripe = None

try:
    import paypalrestsdk  # pyright: ignore[reportMissingImports]
except ImportError:
    paypalrestsdk = None

from django.conf import settings
from django.utils import timezone
from decimal import Decimal

from .models import SubscriptionPayment


class PaymentService:
    """Base payment service class"""
    
    def __init__(self):
        self.currency = 'usd'
    
    def create_payment(self, subscription, amount, frequency):
        """Create a payment record"""
        return SubscriptionPayment.objects.create(
            subscription=subscription,
            amount=amount,
            payment_method=self.payment_method,
            status='pending'
        )


class StripePaymentService(PaymentService):
    """Stripe payment processing service"""
    
    def __init__(self):
        super().__init__()
        self.payment_method = 'stripe'
        stripe.api_key = settings.STRIPE_SECRET_KEY
    
    def create_payment_intent(self, subscription, amount, frequency):
        """Create a Stripe Payment Intent"""
        try:
            # Create payment record
            payment = self.create_payment(subscription, amount, frequency)
            
            # Create Stripe customer if not exists
            customer = self._get_or_create_customer(subscription.user)
            
            # Create payment intent
            intent = stripe.PaymentIntent.create(
                amount=int(amount * 100),  # Convert to cents
                currency=self.currency,
                customer=customer.id,
                metadata={
                    'subscription_id': subscription.id,
                    'payment_id': payment.id,
                    'user_id': subscription.user.id,
                    'plan_name': subscription.plan.name,
                    'frequency': frequency,
                },
                automatic_payment_methods={
                    'enabled': True,
                },
            )
            
            # Update payment record with intent ID
            payment.payment_intent_id = intent.id
            payment.save()
            
            return {
                'success': True,
                'client_secret': intent.client_secret,
                'payment_id': payment.id,
            }
            
        except stripe.error.StripeError as e:
            return {
                'success': False,
                'error': str(e),
            }
    
    def _get_or_create_customer(self, user):
        """Get or create Stripe customer"""
        try:
            # Try to find existing customer
            customers = stripe.Customer.list(email=user.email, limit=1)
            if customers.data:
                return customers.data[0]
            
            # Create new customer
            return stripe.Customer.create(
                email=user.email,
                name=f"{user.first_name} {user.last_name}",
                metadata={
                    'user_id': user.id,
                }
            )
        except stripe.error.StripeError:
            # If customer creation fails, create a basic one
            return stripe.Customer.create(
                email=user.email,
                name=f"{user.first_name} {user.last_name}",
            )
    
    def confirm_payment(self, payment_intent_id):
        """Confirm payment completion"""
        try:
            intent = stripe.PaymentIntent.retrieve(payment_intent_id)
            
            if intent.status == 'succeeded':
                # Find payment record
                payment = SubscriptionPayment.objects.get(
                    payment_intent_id=payment_intent_id
                )
                payment.complete_payment(transaction_id=intent.id)
                return {'success': True, 'payment': payment}
            else:
                return {'success': False, 'error': f'Payment failed: {intent.status}'}
                
        except stripe.error.StripeError as e:
            return {'success': False, 'error': str(e)}
        except SubscriptionPayment.DoesNotExist:
            return {'success': False, 'error': 'Payment record not found'}


class PayPalPaymentService(PaymentService):
    """PayPal payment processing service"""
    
    def __init__(self):
        super().__init__()
        self.payment_method = 'paypal'
        
        # Configure PayPal
        paypalrestsdk.configure({
            "mode": settings.PAYPAL_MODE,  # "sandbox" or "live"
            "client_id": settings.PAYPAL_CLIENT_ID,
            "client_secret": settings.PAYPAL_CLIENT_SECRET
        })
    
    def create_payment(self, subscription, amount, frequency):
        """Create a PayPal payment"""
        try:
            # Create payment record
            payment = self.create_payment(subscription, amount, frequency)
            
            # Create PayPal payment
            paypal_payment = paypalrestsdk.Payment({
                "intent": "sale",
                "payer": {
                    "payment_method": "paypal"
                },
                "redirect_urls": {
                    "return_url": f"{settings.BASE_URL}/accounts/subscription/payment/paypal/success/",
                    "cancel_url": f"{settings.BASE_URL}/accounts/subscription/payment/paypal/cancel/"
                },
                "transactions": [{
                    "amount": {
                        "total": str(amount),
                        "currency": "USD"
                    },
                    "description": f"Subscription to {subscription.plan.name} ({frequency})",
                    "custom": str(payment.id),
                }]
            })
            
            if paypal_payment.create():
                # Update payment record with PayPal payment ID
                payment.paypal_payment_id = paypal_payment.id
                payment.save()
                
                # Get approval URL
                approval_url = None
                for link in paypal_payment.links:
                    if link.rel == "approval_url":
                        approval_url = link.href
                        break
                
                return {
                    'success': True,
                    'approval_url': approval_url,
                    'payment_id': payment.id,
                }
            else:
                return {
                    'success': False,
                    'error': paypal_payment.error,
                }
                
        except Exception as e:
            return {
                'success': False,
                'error': str(e),
            }
    
    def execute_payment(self, payment_id, payer_id):
        """Execute PayPal payment after approval"""
        try:
            # Find payment record
            payment = SubscriptionPayment.objects.get(paypal_payment_id=payment_id)
            
            # Execute PayPal payment
            paypal_payment = paypalrestsdk.Payment.find(payment_id)
            execution = paypal_payment.execute({"payer_id": payer_id})
            
            if execution:
                payment.complete_payment(transaction_id=payment_id)
                return {'success': True, 'payment': payment}
            else:
                payment.fail_payment(reason="PayPal execution failed")
                return {'success': False, 'error': 'Payment execution failed'}
                
        except Exception as e:
            return {'success': False, 'error': str(e)}


class WireTransferPaymentService(PaymentService):
    """Wire transfer payment service (existing functionality)"""
    
    def __init__(self):
        super().__init__()
        self.payment_method = 'wire_transfer'
    
    def create_payment(self, subscription, amount, frequency, transaction_details, reference_number=None):
        """Create wire transfer payment record"""
        return SubscriptionPayment.objects.create(
            subscription=subscription,
            amount=amount,
            payment_method=self.payment_method,
            status='pending',
            transaction_details=transaction_details,
            reference_number=reference_number or '',
        )


def get_payment_service(payment_method):
    """Factory function to get payment service"""
    services = {
        'stripe': StripePaymentService,
        'paypal': PayPalPaymentService,
        'wire_transfer': WireTransferPaymentService,
    }
    
    service_class = services.get(payment_method)
    if service_class:
        return service_class()
    else:
        raise ValueError(f"Unsupported payment method: {payment_method}")
