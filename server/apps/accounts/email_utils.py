#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Email Utils module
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
Email utilities for payment and subscription notifications
"""
from django.core.mail import send_mail
from django.template.loader import render_to_string
from django.conf import settings
from django.utils import timezone
import logging

logger = logging.getLogger(__name__)


def send_refund_notification(payment, refund_amount, is_full_refund):
    """
    Send email notification to user about refund
    """
    try:
        user = payment.subscription.user
        subject = f"Refund Processed - Payment #{payment.id}"
        
        context = {
            'user': user,
            'payment': payment,
            'refund_amount': refund_amount,
            'is_full_refund': is_full_refund,
            'refund_date': timezone.now(),
            'site_name': getattr(settings, 'SITE_NAME', 'ExpoScholar'),
            'support_email': getattr(settings, 'SUPPORT_EMAIL', 'support@exposcholar.com'),
        }
        
        # Render email template
        html_message = render_to_string('accounts/emails/refund_notification.html', context)
        plain_message = render_to_string('accounts/emails/refund_notification.txt', context)
        
        # Send email
        send_mail(
            subject=subject,
            message=plain_message,
            from_email=getattr(settings, 'DEFAULT_FROM_EMAIL', 'noreply@exposcholar.com'),
            recipient_list=[user.email],
            html_message=html_message,
            fail_silently=False,
        )
        
        logger.info(f"Refund notification sent to {user.email} for payment {payment.id}")
        
    except Exception as e:
        logger.error(f"Failed to send refund notification for payment {payment.id}: {str(e)}")


def send_payment_approval_notification(payment):
    """
    Send email notification to user about payment approval
    """
    try:
        user = payment.subscription.user
        subject = f"Payment Approved - Subscription Activated"
        
        context = {
            'user': user,
            'payment': payment,
            'subscription': payment.subscription,
            'approval_date': timezone.now(),
            'site_name': getattr(settings, 'SITE_NAME', 'ExpoScholar'),
            'support_email': getattr(settings, 'SUPPORT_EMAIL', 'support@exposcholar.com'),
        }
        
        # Render email template
        html_message = render_to_string('accounts/emails/payment_approval.html', context)
        plain_message = render_to_string('accounts/emails/payment_approval.txt', context)
        
        # Send email
        send_mail(
            subject=subject,
            message=plain_message,
            from_email=getattr(settings, 'DEFAULT_FROM_EMAIL', 'noreply@exposcholar.com'),
            recipient_list=[user.email],
            html_message=html_message,
            fail_silently=False,
        )
        
        logger.info(f"Payment approval notification sent to {user.email} for payment {payment.id}")
        
    except Exception as e:
        logger.error(f"Failed to send payment approval notification for payment {payment.id}: {str(e)}")


def send_payment_rejection_notification(payment, rejection_reason):
    """
    Send email notification to user about payment rejection
    """
    try:
        user = payment.subscription.user
        subject = f"Payment Rejected - Action Required"
        
        context = {
            'user': user,
            'payment': payment,
            'subscription': payment.subscription,
            'rejection_reason': rejection_reason,
            'rejection_date': timezone.now(),
            'site_name': getattr(settings, 'SITE_NAME', 'ExpoScholar'),
            'support_email': getattr(settings, 'SUPPORT_EMAIL', 'support@exposcholar.com'),
        }
        
        # Render email template
        html_message = render_to_string('accounts/emails/payment_rejection.html', context)
        plain_message = render_to_string('accounts/emails/payment_rejection.txt', context)
        
        # Send email
        send_mail(
            subject=subject,
            message=plain_message,
            from_email=getattr(settings, 'DEFAULT_FROM_EMAIL', 'noreply@exposcholar.com'),
            recipient_list=[user.email],
            html_message=html_message,
            fail_silently=False,
        )
        
        logger.info(f"Payment rejection notification sent to {user.email} for payment {payment.id}")
        
    except Exception as e:
        logger.error(f"Failed to send payment rejection notification for payment {payment.id}: {str(e)}")


def send_subscription_expiration_notification(subscription):
    """
    Send email notification to user about subscription expiration
    """
    try:
        user = subscription.user
        subject = f"Subscription Expired - Account Downgraded"
        
        context = {
            'user': user,
            'subscription': subscription,
            'expiration_date': subscription.end_date,
            'site_name': getattr(settings, 'SITE_NAME', 'ExpoScholar'),
            'support_email': getattr(settings, 'SUPPORT_EMAIL', 'support@exposcholar.com'),
        }
        
        # Render email template
        html_message = render_to_string('accounts/emails/subscription_expired.html', context)
        plain_message = render_to_string('accounts/emails/subscription_expired.txt', context)
        
        # Send email
        send_mail(
            subject=subject,
            message=plain_message,
            from_email=getattr(settings, 'DEFAULT_FROM_EMAIL', 'noreply@exposcholar.com'),
            recipient_list=[user.email],
            html_message=html_message,
            fail_silently=False,
        )
        
        logger.info(f"Subscription expiration notification sent to {user.email} for subscription {subscription.id}")
        
    except Exception as e:
        logger.error(f"Failed to send subscription expiration notification for subscription {subscription.id}: {str(e)}")


def send_payment_reminder_notification(subscription, days_until_expiry):
    """
    Send email notification to user about upcoming payment
    """
    try:
        user = subscription.user
        subject = f"Payment Reminder - {days_until_expiry} days until renewal"
        
        context = {
            'user': user,
            'subscription': subscription,
            'days_until_expiry': days_until_expiry,
            'renewal_date': subscription.end_date,
            'site_name': getattr(settings, 'SITE_NAME', 'ExpoScholar'),
            'support_email': getattr(settings, 'SUPPORT_EMAIL', 'support@exposcholar.com'),
        }
        
        # Render email template
        html_message = render_to_string('accounts/emails/payment_reminder.html', context)
        plain_message = render_to_string('accounts/emails/payment_reminder.txt', context)
        
        # Send email
        send_mail(
            subject=subject,
            message=plain_message,
            from_email=getattr(settings, 'DEFAULT_FROM_EMAIL', 'noreply@exposcholar.com'),
            recipient_list=[user.email],
            html_message=html_message,
            fail_silently=False,
        )
        
        logger.info(f"Payment reminder sent to {user.email} for subscription {subscription.id}")
        
    except Exception as e:
        logger.error(f"Failed to send payment reminder for subscription {subscription.id}: {str(e)}")
