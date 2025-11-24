#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Webhooks module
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
Webhook handlers for payment gateway notifications
"""
# pyright: reportMissingImports=false
import json
import logging
from django.http import HttpResponse, HttpResponseBadRequest  # pyright: ignore[reportMissingImports]
from django.views.decorators.csrf import csrf_exempt  # pyright: ignore[reportMissingImports]
from django.views.decorators.http import require_POST  # pyright: ignore[reportMissingImports]
from django.conf import settings  # pyright: ignore[reportMissingImports]
from django.utils import timezone  # pyright: ignore[reportMissingImports]
from django.db import transaction  # pyright: ignore[reportMissingImports]

try:
    import stripe  # pyright: ignore[reportMissingImports]
except ImportError:
    stripe = None

try:
    import paypalrestsdk  # pyright: ignore[reportMissingImports]
except ImportError:
    paypalrestsdk = None

from .models import SubscriptionPayment
from .payment_services import get_payment_service

logger = logging.getLogger(__name__)


@csrf_exempt
@require_POST
def stripe_webhook(request):
    """
    Handle Stripe webhook events
    """
    payload = request.body
    sig_header = request.META.get('HTTP_STRIPE_SIGNATURE')
    endpoint_secret = settings.STRIPE_WEBHOOK_SECRET

    # Log webhook receipt
    from .audit_logging import log_webhook_received
    webhook_data = {
        'source': 'stripe',
        'type': 'webhook_received',
        'signature': sig_header,
        'payload_size': len(payload)
    }
    log_webhook_received(
        webhook_data,
        ip_address=request.META.get('REMOTE_ADDR'),
        user_agent=request.META.get('HTTP_USER_AGENT')
    )

    try:
        event = stripe.Webhook.construct_event(
            payload, sig_header, endpoint_secret
        )
    except ValueError as e:
        logger.error(f"Invalid payload: {e}")
        return HttpResponseBadRequest("Invalid payload")
    except stripe.error.SignatureVerificationError as e:
        logger.error(f"Invalid signature: {e}")
        return HttpResponseBadRequest("Invalid signature")

    # Handle the event
    try:
        if event['type'] == 'payment_intent.succeeded':
            handle_stripe_payment_succeeded(event['data']['object'])
        elif event['type'] == 'payment_intent.payment_failed':
            handle_stripe_payment_failed(event['data']['object'])
        elif event['type'] == 'payment_intent.canceled':
            handle_stripe_payment_canceled(event['data']['object'])
        elif event['type'] == 'customer.subscription.created':
            handle_stripe_subscription_created(event['data']['object'])
        elif event['type'] == 'customer.subscription.updated':
            handle_stripe_subscription_updated(event['data']['object'])
        elif event['type'] == 'customer.subscription.deleted':
            handle_stripe_subscription_deleted(event['data']['object'])
        else:
            logger.info(f"Unhandled event type: {event['type']}")

        # Log successful webhook processing
        from .audit_logging import log_webhook_processed
        log_webhook_processed(
            webhook_data,
            success=True,
            ip_address=request.META.get('REMOTE_ADDR'),
            user_agent=request.META.get('HTTP_USER_AGENT')
        )
        
        return HttpResponse(status=200)
    except Exception as e:
        logger.error(f"Error processing webhook: {e}")
        
        # Log failed webhook processing
        from .audit_logging import log_webhook_processed
        log_webhook_processed(
            webhook_data,
            success=False,
            error_message=str(e),
            ip_address=request.META.get('REMOTE_ADDR'),
            user_agent=request.META.get('HTTP_USER_AGENT')
        )
        
        return HttpResponseBadRequest("Error processing webhook")


def handle_stripe_payment_succeeded(payment_intent):
    """
    Handle successful Stripe payment
    """
    try:
        with transaction.atomic():
            payment = SubscriptionPayment.objects.get(
                payment_intent_id=payment_intent['id']
            )
            
            # Update payment status
            payment.complete_payment(transaction_id=payment_intent['id'])
            
            logger.info(f"Payment succeeded: {payment.id} - {payment_intent['id']}")
            
    except SubscriptionPayment.DoesNotExist:
        logger.error(f"Payment not found: {payment_intent['id']}")
    except Exception as e:
        logger.error(f"Error handling payment success: {e}")


def handle_stripe_payment_failed(payment_intent):
    """
    Handle failed Stripe payment
    """
    try:
        with transaction.atomic():
            payment = SubscriptionPayment.objects.get(
                payment_intent_id=payment_intent['id']
            )
            
            # Update payment status
            payment.fail_payment(reason="Payment failed")
            
            logger.info(f"Payment failed: {payment.id} - {payment_intent['id']}")
            
    except SubscriptionPayment.DoesNotExist:
        logger.error(f"Payment not found: {payment_intent['id']}")
    except Exception as e:
        logger.error(f"Error handling payment failure: {e}")


def handle_stripe_payment_canceled(payment_intent):
    """
    Handle canceled Stripe payment
    """
    try:
        with transaction.atomic():
            payment = SubscriptionPayment.objects.get(
                payment_intent_id=payment_intent['id']
            )
            
            # Update payment status
            payment.fail_payment(reason="Payment canceled")
            
            logger.info(f"Payment canceled: {payment.id} - {payment_intent['id']}")
            
    except SubscriptionPayment.DoesNotExist:
        logger.error(f"Payment not found: {payment_intent['id']}")
    except Exception as e:
        logger.error(f"Error handling payment cancellation: {e}")


def handle_stripe_subscription_created(subscription):
    """
    Handle Stripe subscription creation
    """
    try:
        logger.info(f"Stripe subscription created: {subscription['id']}")
        # Add any additional logic for subscription creation
    except Exception as e:
        logger.error(f"Error handling subscription creation: {e}")


def handle_stripe_subscription_updated(subscription):
    """
    Handle Stripe subscription update
    """
    try:
        logger.info(f"Stripe subscription updated: {subscription['id']}")
        # Add any additional logic for subscription updates
    except Exception as e:
        logger.error(f"Error handling subscription update: {e}")


def handle_stripe_subscription_deleted(subscription):
    """
    Handle Stripe subscription deletion
    """
    try:
        logger.info(f"Stripe subscription deleted: {subscription['id']}")
        # Add any additional logic for subscription deletion
    except Exception as e:
        logger.error(f"Error handling subscription deletion: {e}")


@csrf_exempt
@require_POST
def paypal_webhook(request):
    """
    Handle PayPal webhook events
    """
    try:
        # Parse the webhook payload
        payload = json.loads(request.body.decode('utf-8'))
        
        # Verify webhook signature (implement based on PayPal's requirements)
        if not verify_paypal_webhook(request):
            logger.error("Invalid PayPal webhook signature")
            return HttpResponseBadRequest("Invalid signature")
        
        # Handle the event
        event_type = payload.get('event_type')
        
        if event_type == 'PAYMENT.SALE.COMPLETED':
            handle_paypal_payment_completed(payload)
        elif event_type == 'PAYMENT.SALE.DENIED':
            handle_paypal_payment_denied(payload)
        elif event_type == 'PAYMENT.SALE.REFUNDED':
            handle_paypal_payment_refunded(payload)
        elif event_type == 'BILLING.SUBSCRIPTION.CREATED':
            handle_paypal_subscription_created(payload)
        elif event_type == 'BILLING.SUBSCRIPTION.ACTIVATED':
            handle_paypal_subscription_activated(payload)
        elif event_type == 'BILLING.SUBSCRIPTION.CANCELLED':
            handle_paypal_subscription_cancelled(payload)
        else:
            logger.info(f"Unhandled PayPal event type: {event_type}")
        
        return HttpResponse(status=200)
        
    except json.JSONDecodeError as e:
        logger.error(f"Invalid JSON payload: {e}")
        return HttpResponseBadRequest("Invalid JSON payload")
    except Exception as e:
        logger.error(f"Error processing PayPal webhook: {e}")
        return HttpResponseBadRequest("Error processing webhook")


def verify_paypal_webhook(request):
    """
    Verify PayPal webhook signature
    """
    try:
        # Get webhook signature from headers
        signature = request.META.get('HTTP_PAYPAL_TRANSMISSION_SIG', '')
        cert_id = request.META.get('HTTP_PAYPAL_CERT_ID', '')
        auth_algo = request.META.get('HTTP_PAYPAL_AUTH_ALGO', '')
        transmission_id = request.META.get('HTTP_PAYPAL_TRANSMISSION_ID', '')
        timestamp = request.META.get('HTTP_PAYPAL_TRANSMISSION_TIME', '')
        
        # Validate required headers
        if not all([signature, cert_id, auth_algo, transmission_id, timestamp]):
            logger.warning("Missing PayPal webhook verification headers")
            return False
        
        # Get webhook secret from settings
        webhook_secret = getattr(settings, 'PAYPAL_WEBHOOK_SECRET', '')
        if not webhook_secret:
            logger.error("PayPal webhook secret not configured")
            return False
        
        # Create verification string
        verification_string = f"{transmission_id}|{timestamp}|{webhook_secret}"
        
        # Verify signature using HMAC-SHA256
        import hmac
        import hashlib
        
        expected_signature = hmac.new(
            webhook_secret.encode('utf-8'),
            verification_string.encode('utf-8'),
            hashlib.sha256
        ).hexdigest()
        
        # Compare signatures
        if not hmac.compare_digest(signature, expected_signature):
            logger.warning("PayPal webhook signature verification failed")
            return False
        
        return True
        
    except Exception as e:
        logger.error(f"Error verifying PayPal webhook: {e}")
        return False


def handle_paypal_payment_completed(payload):
    """
    Handle completed PayPal payment
    """
    try:
        with transaction.atomic():
            payment_id = payload.get('resource', {}).get('parent_payment')
            payment = SubscriptionPayment.objects.get(
                paypal_payment_id=payment_id
            )
            
            # Update payment status
            payment.complete_payment(transaction_id=payment_id)
            
            logger.info(f"PayPal payment completed: {payment.id} - {payment_id}")
            
    except SubscriptionPayment.DoesNotExist:
        logger.error(f"PayPal payment not found: {payment_id}")
    except Exception as e:
        logger.error(f"Error handling PayPal payment completion: {e}")


def handle_paypal_payment_denied(payload):
    """
    Handle denied PayPal payment
    """
    try:
        with transaction.atomic():
            payment_id = payload.get('resource', {}).get('parent_payment')
            payment = SubscriptionPayment.objects.get(
                paypal_payment_id=payment_id
            )
            
            # Update payment status
            payment.fail_payment(reason="Payment denied")
            
            logger.info(f"PayPal payment denied: {payment.id} - {payment_id}")
            
    except SubscriptionPayment.DoesNotExist:
        logger.error(f"PayPal payment not found: {payment_id}")
    except Exception as e:
        logger.error(f"Error handling PayPal payment denial: {e}")


def handle_paypal_payment_refunded(payload):
    """
    Handle refunded PayPal payment
    """
    try:
        with transaction.atomic():
            payment_id = payload.get('resource', {}).get('parent_payment')
            payment = SubscriptionPayment.objects.get(
                paypal_payment_id=payment_id
            )
            
            # Update payment status
            payment.status = 'refunded'
            payment.verification_date = timezone.now()
            payment.save()
            
            logger.info(f"PayPal payment refunded: {payment.id} - {payment_id}")
            
    except SubscriptionPayment.DoesNotExist:
        logger.error(f"PayPal payment not found: {payment_id}")
    except Exception as e:
        logger.error(f"Error handling PayPal payment refund: {e}")


def handle_paypal_subscription_created(payload):
    """
    Handle PayPal subscription creation
    """
    try:
        subscription_id = payload.get('resource', {}).get('id')
        logger.info(f"PayPal subscription created: {subscription_id}")
        # Add any additional logic for subscription creation
    except Exception as e:
        logger.error(f"Error handling PayPal subscription creation: {e}")


def handle_paypal_subscription_activated(payload):
    """
    Handle PayPal subscription activation
    """
    try:
        subscription_id = payload.get('resource', {}).get('id')
        logger.info(f"PayPal subscription activated: {subscription_id}")
        # Add any additional logic for subscription activation
    except Exception as e:
        logger.error(f"Error handling PayPal subscription activation: {e}")


def handle_paypal_subscription_cancelled(payload):
    """
    Handle PayPal subscription cancellation
    """
    try:
        subscription_id = payload.get('resource', {}).get('id')
        logger.info(f"PayPal subscription cancelled: {subscription_id}")
        # Add any additional logic for subscription cancellation
    except Exception as e:
        logger.error(f"Error handling PayPal subscription cancellation: {e}")


@csrf_exempt
@require_POST
def payment_webhook_test(request):
    """
    Test webhook endpoint for development
    """
    try:
        payload = json.loads(request.body.decode('utf-8'))
        logger.info(f"Test webhook received: {payload}")
        return HttpResponse(status=200)
    except Exception as e:
        logger.error(f"Error in test webhook: {e}")
        return HttpResponseBadRequest("Error processing test webhook")
