#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Email Automation module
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
Email automation system for ExpoScholar
Comprehensive email notifications for payments, subscriptions, and system events
"""
import logging
from typing import Dict, List, Optional, Any
from django.core.mail import send_mail, EmailMultiAlternatives  # pyright: ignore[reportMissingImports]
from django.template.loader import render_to_string  # pyright: ignore[reportMissingImports]
from django.conf import settings  # pyright: ignore[reportMissingImports]
from django.utils import timezone  # pyright: ignore[reportMissingImports]
from django.contrib.auth import get_user_model  # pyright: ignore[reportMissingImports]
from .models import SubscriptionPayment, Subscription
from .audit_logging import log_system_event

logger = logging.getLogger(__name__)
User = get_user_model()


class EmailAutomation:
    """
    Comprehensive email automation system
    """
    
    @staticmethod
    def send_payment_confirmation(payment: SubscriptionPayment, user: User) -> bool:
        """
        Send payment confirmation email
        """
        try:
            context = {
                'user': user,
                'payment': payment,
                'subscription': payment.subscription,
                'amount': payment.amount,
                'currency': payment.currency,
                'payment_method': payment.payment_method,
                'transaction_id': payment.transaction_id,
                'date': payment.created_at,
                'site_name': 'ExpoScholar',
                'support_email': 'support@exposcholar.com'
            }
            
            subject = f"Payment Confirmation - ${payment.amount} {payment.currency}"
            
            # Render HTML template
            html_content = render_to_string('accounts/emails/payment_confirmation.html', context)
            text_content = render_to_string('accounts/emails/payment_confirmation.txt', context)
            
            # Send email
            email = EmailMultiAlternatives(
                subject=subject,
                body=text_content,
                from_email=settings.DEFAULT_FROM_EMAIL,
                to=[user.email]
            )
            email.attach_alternative(html_content, "text/html")
            
            result = email.send()
            
            # Log email sending
            log_system_event(
                f"Payment confirmation email sent to {user.email}",
                event_type='email_sent',
                metadata={
                    'email_type': 'payment_confirmation',
                    'user_id': user.id,
                    'payment_id': payment.id,
                    'amount': payment.amount,
                    'success': result > 0
                }
            )
            
            return result > 0
            
        except Exception as e:
            logger.error(f"Error sending payment confirmation email: {e}")
            return False
    
    @staticmethod
    def send_payment_failure(payment: SubscriptionPayment, user: User, error_message: str = None) -> bool:
        """
        Send payment failure notification email
        """
        try:
            context = {
                'user': user,
                'payment': payment,
                'subscription': payment.subscription,
                'amount': payment.amount,
                'currency': payment.currency,
                'payment_method': payment.payment_method,
                'error_message': error_message,
                'date': payment.created_at,
                'site_name': 'ExpoScholar',
                'support_email': 'support@exposcholar.com'
            }
            
            subject = f"Payment Failed - ${payment.amount} {payment.currency}"
            
            # Render templates
            html_content = render_to_string('accounts/emails/payment_failure.html', context)
            text_content = render_to_string('accounts/emails/payment_failure.txt', context)
            
            # Send email
            email = EmailMultiAlternatives(
                subject=subject,
                body=text_content,
                from_email=settings.DEFAULT_FROM_EMAIL,
                to=[user.email]
            )
            email.attach_alternative(html_content, "text/html")
            
            result = email.send()
            
            # Log email sending
            log_system_event(
                f"Payment failure email sent to {user.email}",
                event_type='email_sent',
                metadata={
                    'email_type': 'payment_failure',
                    'user_id': user.id,
                    'payment_id': payment.id,
                    'amount': payment.amount,
                    'error_message': error_message,
                    'success': result > 0
                }
            )
            
            return result > 0
            
        except Exception as e:
            logger.error(f"Error sending payment failure email: {e}")
            return False
    
    @staticmethod
    def send_subscription_activation(subscription: Subscription, user: User) -> bool:
        """
        Send subscription activation email
        """
        try:
            context = {
                'user': user,
                'subscription': subscription,
                'plan': subscription.plan,
                'start_date': subscription.start_date,
                'end_date': subscription.end_date,
                'payment_frequency': subscription.payment_frequency,
                'site_name': 'ExpoScholar',
                'support_email': 'support@exposcholar.com'
            }
            
            subject = f"Subscription Activated - {subscription.plan.name} Plan"
            
            # Render templates
            html_content = render_to_string('accounts/emails/subscription_activation.html', context)
            text_content = render_to_string('accounts/emails/subscription_activation.txt', context)
            
            # Send email
            email = EmailMultiAlternatives(
                subject=subject,
                body=text_content,
                from_email=settings.DEFAULT_FROM_EMAIL,
                to=[user.email]
            )
            email.attach_alternative(html_content, "text/html")
            
            result = email.send()
            
            # Log email sending
            log_system_event(
                f"Subscription activation email sent to {user.email}",
                event_type='email_sent',
                metadata={
                    'email_type': 'subscription_activation',
                    'user_id': user.id,
                    'subscription_id': subscription.id,
                    'plan_name': subscription.plan.name,
                    'success': result > 0
                }
            )
            
            return result > 0
            
        except Exception as e:
            logger.error(f"Error sending subscription activation email: {e}")
            return False
    
    @staticmethod
    def send_subscription_cancellation(subscription: Subscription, user: User, reason: str = None) -> bool:
        """
        Send subscription cancellation email
        """
        try:
            context = {
                'user': user,
                'subscription': subscription,
                'plan': subscription.plan,
                'cancellation_date': timezone.now(),
                'end_date': subscription.end_date,
                'reason': reason,
                'site_name': 'ExpoScholar',
                'support_email': 'support@exposcholar.com'
            }
            
            subject = f"Subscription Cancelled - {subscription.plan.name} Plan"
            
            # Render templates
            html_content = render_to_string('accounts/emails/subscription_cancellation.html', context)
            text_content = render_to_string('accounts/emails/subscription_cancellation.txt', context)
            
            # Send email
            email = EmailMultiAlternatives(
                subject=subject,
                body=text_content,
                from_email=settings.DEFAULT_FROM_EMAIL,
                to=[user.email]
            )
            email.attach_alternative(html_content, "text/html")
            
            result = email.send()
            
            # Log email sending
            log_system_event(
                f"Subscription cancellation email sent to {user.email}",
                event_type='email_sent',
                metadata={
                    'email_type': 'subscription_cancellation',
                    'user_id': user.id,
                    'subscription_id': subscription.id,
                    'plan_name': subscription.plan.name,
                    'reason': reason,
                    'success': result > 0
                }
            )
            
            return result > 0
            
        except Exception as e:
            logger.error(f"Error sending subscription cancellation email: {e}")
            return False
    
    @staticmethod
    def send_renewal_reminder(subscription: Subscription, user: User, days_until_expiry: int) -> bool:
        """
        Send subscription renewal reminder email
        """
        try:
            context = {
                'user': user,
                'subscription': subscription,
                'plan': subscription.plan,
                'end_date': subscription.end_date,
                'days_until_expiry': days_until_expiry,
                'site_name': 'ExpoScholar',
                'support_email': 'support@exposcholar.com'
            }
            
            subject = f"Subscription Renewal Reminder - {subscription.plan.name} Plan"
            
            # Render templates
            html_content = render_to_string('accounts/emails/renewal_reminder.html', context)
            text_content = render_to_string('accounts/emails/renewal_reminder.txt', context)
            
            # Send email
            email = EmailMultiAlternatives(
                subject=subject,
                body=text_content,
                from_email=settings.DEFAULT_FROM_EMAIL,
                to=[user.email]
            )
            email.attach_alternative(html_content, "text/html")
            
            result = email.send()
            
            # Log email sending
            log_system_event(
                f"Renewal reminder email sent to {user.email}",
                event_type='email_sent',
                metadata={
                    'email_type': 'renewal_reminder',
                    'user_id': user.id,
                    'subscription_id': subscription.id,
                    'plan_name': subscription.plan.name,
                    'days_until_expiry': days_until_expiry,
                    'success': result > 0
                }
            )
            
            return result > 0
            
        except Exception as e:
            logger.error(f"Error sending renewal reminder email: {e}")
            return False
    
    @staticmethod
    def send_admin_payment_alert(payment: SubscriptionPayment, user: User, alert_type: str) -> bool:
        """
        Send admin payment alert email
        """
        try:
            # Get admin users
            admin_users = User.objects.filter(is_staff=True, is_active=True)
            admin_emails = [admin.email for admin in admin_users if admin.email]
            
            if not admin_emails:
                logger.warning("No admin emails found for payment alert")
                return False
            
            context = {
                'payment': payment,
                'user': user,
                'subscription': payment.subscription,
                'alert_type': alert_type,
                'amount': payment.amount,
                'currency': payment.currency,
                'payment_method': payment.payment_method,
                'date': payment.created_at,
                'site_name': 'ExpoScholar'
            }
            
            subject = f"Admin Alert: {alert_type} - Payment ${payment.amount} {payment.currency}"
            
            # Render templates
            html_content = render_to_string('accounts/emails/admin_payment_alert.html', context)
            text_content = render_to_string('accounts/emails/admin_payment_alert.txt', context)
            
            # Send email
            email = EmailMultiAlternatives(
                subject=subject,
                body=text_content,
                from_email=settings.DEFAULT_FROM_EMAIL,
                to=admin_emails
            )
            email.attach_alternative(html_content, "text/html")
            
            result = email.send()
            
            # Log email sending
            log_system_event(
                f"Admin payment alert email sent to {len(admin_emails)} admins",
                event_type='email_sent',
                metadata={
                    'email_type': 'admin_payment_alert',
                    'alert_type': alert_type,
                    'payment_id': payment.id,
                    'user_id': user.id,
                    'amount': payment.amount,
                    'admin_count': len(admin_emails),
                    'success': result > 0
                }
            )
            
            return result > 0
            
        except Exception as e:
            logger.error(f"Error sending admin payment alert email: {e}")
            return False
    
    @staticmethod
    def send_fraud_alert(payment: SubscriptionPayment, user: User, risk_analysis: Dict) -> bool:
        """
        Send fraud alert email to admins
        """
        try:
            # Get admin users
            admin_users = User.objects.filter(is_staff=True, is_active=True)
            admin_emails = [admin.email for admin in admin_users if admin.email]
            
            if not admin_emails:
                logger.warning("No admin emails found for fraud alert")
                return False
            
            context = {
                'payment': payment,
                'user': user,
                'subscription': payment.subscription,
                'risk_analysis': risk_analysis,
                'risk_score': risk_analysis.get('risk_score', 0),
                'risk_level': risk_analysis.get('risk_level', 'UNKNOWN'),
                'risk_factors': risk_analysis.get('risk_factors', []),
                'amount': payment.amount,
                'currency': payment.currency,
                'payment_method': payment.payment_method,
                'date': payment.created_at,
                'site_name': 'ExpoScholar'
            }
            
            subject = f"Fraud Alert: High Risk Payment - ${payment.amount} {payment.currency}"
            
            # Render templates
            html_content = render_to_string('accounts/emails/fraud_alert.html', context)
            text_content = render_to_string('accounts/emails/fraud_alert.txt', context)
            
            # Send email
            email = EmailMultiAlternatives(
                subject=subject,
                body=text_content,
                from_email=settings.DEFAULT_FROM_EMAIL,
                to=admin_emails
            )
            email.attach_alternative(html_content, "text/html")
            
            result = email.send()
            
            # Log email sending
            log_system_event(
                f"Fraud alert email sent to {len(admin_emails)} admins",
                event_type='email_sent',
                metadata={
                    'email_type': 'fraud_alert',
                    'payment_id': payment.id,
                    'user_id': user.id,
                    'risk_score': risk_analysis.get('risk_score', 0),
                    'risk_level': risk_analysis.get('risk_level', 'UNKNOWN'),
                    'admin_count': len(admin_emails),
                    'success': result > 0
                }
            )
            
            return result > 0
            
        except Exception as e:
            logger.error(f"Error sending fraud alert email: {e}")
            return False
    
    @staticmethod
    def send_system_alert(alert_type: str, message: str, severity: str = 'medium') -> bool:
        """
        Send system alert email to admins
        """
        try:
            # Get admin users
            admin_users = User.objects.filter(is_staff=True, is_active=True)
            admin_emails = [admin.email for admin in admin_users if admin.email]
            
            if not admin_emails:
                logger.warning("No admin emails found for system alert")
                return False
            
            context = {
                'alert_type': alert_type,
                'message': message,
                'severity': severity,
                'timestamp': timezone.now(),
                'site_name': 'ExpoScholar'
            }
            
            subject = f"System Alert: {alert_type} - {severity.upper()}"
            
            # Render templates
            html_content = render_to_string('accounts/emails/system_alert.html', context)
            text_content = render_to_string('accounts/emails/system_alert.txt', context)
            
            # Send email
            email = EmailMultiAlternatives(
                subject=subject,
                body=text_content,
                from_email=settings.DEFAULT_FROM_EMAIL,
                to=admin_emails
            )
            email.attach_alternative(html_content, "text/html")
            
            result = email.send()
            
            # Log email sending
            log_system_event(
                f"System alert email sent to {len(admin_emails)} admins",
                event_type='email_sent',
                metadata={
                    'email_type': 'system_alert',
                    'alert_type': alert_type,
                    'severity': severity,
                    'admin_count': len(admin_emails),
                    'success': result > 0
                }
            )
            
            return result > 0
            
        except Exception as e:
            logger.error(f"Error sending system alert email: {e}")
            return False
    
    @staticmethod
    def send_welcome_email(user: User) -> bool:
        """
        Send welcome email to new user
        """
        try:
            context = {
                'user': user,
                'site_name': 'ExpoScholar',
                'support_email': 'support@exposcholar.com'
            }
            
            subject = "Welcome to ExpoScholar!"
            
            # Render templates
            html_content = render_to_string('accounts/emails/welcome.html', context)
            text_content = render_to_string('accounts/emails/welcome.txt', context)
            
            # Send email
            email = EmailMultiAlternatives(
                subject=subject,
                body=text_content,
                from_email=settings.DEFAULT_FROM_EMAIL,
                to=[user.email]
            )
            email.attach_alternative(html_content, "text/html")
            
            result = email.send()
            
            # Log email sending
            log_system_event(
                f"Welcome email sent to {user.email}",
                event_type='email_sent',
                metadata={
                    'email_type': 'welcome',
                    'user_id': user.id,
                    'success': result > 0
                }
            )
            
            return result > 0
            
        except Exception as e:
            logger.error(f"Error sending welcome email: {e}")
            return False


def send_email_notification(email_type: str, **kwargs) -> bool:
    """
    Convenience function to send email notifications
    """
    try:
        if email_type == 'payment_confirmation':
            return EmailAutomation.send_payment_confirmation(
                kwargs['payment'], kwargs['user']
            )
        elif email_type == 'payment_failure':
            return EmailAutomation.send_payment_failure(
                kwargs['payment'], kwargs['user'], kwargs.get('error_message')
            )
        elif email_type == 'subscription_activation':
            return EmailAutomation.send_subscription_activation(
                kwargs['subscription'], kwargs['user']
            )
        elif email_type == 'subscription_cancellation':
            return EmailAutomation.send_subscription_cancellation(
                kwargs['subscription'], kwargs['user'], kwargs.get('reason')
            )
        elif email_type == 'renewal_reminder':
            return EmailAutomation.send_renewal_reminder(
                kwargs['subscription'], kwargs['user'], kwargs.get('days_until_expiry', 7)
            )
        elif email_type == 'admin_payment_alert':
            return EmailAutomation.send_admin_payment_alert(
                kwargs['payment'], kwargs['user'], kwargs.get('alert_type', 'Payment Alert')
            )
        elif email_type == 'fraud_alert':
            return EmailAutomation.send_fraud_alert(
                kwargs['payment'], kwargs['user'], kwargs.get('risk_analysis', {})
            )
        elif email_type == 'system_alert':
            return EmailAutomation.send_system_alert(
                kwargs.get('alert_type', 'System Alert'),
                kwargs.get('message', ''),
                kwargs.get('severity', 'medium')
            )
        elif email_type == 'welcome':
            return EmailAutomation.send_welcome_email(kwargs['user'])
        else:
            logger.error(f"Unknown email type: {email_type}")
            return False
            
    except Exception as e:
        logger.error(f"Error sending email notification {email_type}: {e}")
        return False
