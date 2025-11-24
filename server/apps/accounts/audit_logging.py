#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Audit Logging module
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
Audit logging system for ExpoScholar
Comprehensive logging for payment operations, admin actions, and security events
"""
import json
import logging
from datetime import datetime, timezone
from typing import Any, Dict, Optional, List
from django.db import models  # pyright: ignore[reportMissingImports]
from django.conf import settings  # pyright: ignore[reportMissingImports]
from django.utils import timezone as django_timezone  # pyright: ignore[reportMissingImports]
from typing import TYPE_CHECKING

if TYPE_CHECKING:  # pragma: no cover - import only for type checkers
    from .models import CustomUser  # pyright: ignore[reportMissingImports]


# Configure audit logger
audit_logger = logging.getLogger('audit')
audit_logger.setLevel(logging.INFO)

# Create file handler for audit logs
if not audit_logger.handlers:
    import os
    log_dir = os.path.join(settings.BASE_DIR, 'logs')
    os.makedirs(log_dir, exist_ok=True)
    
    file_handler = logging.FileHandler(
        os.path.join(log_dir, 'audit.log'),
        encoding='utf-8'
    )
    file_handler.setLevel(logging.INFO)
    
    # Create formatter
    formatter = logging.Formatter(
        '%(asctime)s - %(levelname)s - %(message)s',
        datefmt='%Y-%m-%d %H:%M:%S'
    )
    file_handler.setFormatter(formatter)
    
    audit_logger.addHandler(file_handler)
    audit_logger.propagate = False


class AuditLog(models.Model):
    """
    Database model for audit logging
    Stores structured audit data for compliance and analysis
    """
    EVENT_TYPES = [
        ('payment_created', 'Payment Created'),
        ('payment_approved', 'Payment Approved'),
        ('payment_rejected', 'Payment Rejected'),
        ('payment_refunded', 'Payment Refunded'),
        ('subscription_created', 'Subscription Created'),
        ('subscription_updated', 'Subscription Updated'),
        ('subscription_cancelled', 'Subscription Cancelled'),
        ('subscription_renewed', 'Subscription Renewed'),
        ('admin_login', 'Admin Login'),
        ('admin_logout', 'Admin Logout'),
        ('permission_granted', 'Permission Granted'),
        ('permission_revoked', 'Permission Revoked'),
        ('user_created', 'User Created'),
        ('user_updated', 'User Updated'),
        ('user_deleted', 'User Deleted'),
        ('webhook_received', 'Webhook Received'),
        ('webhook_processed', 'Webhook Processed'),
        ('fraud_detected', 'Fraud Detected'),
        ('security_violation', 'Security Violation'),
        ('system_error', 'System Error'),
        ('data_export', 'Data Export'),
        ('bulk_operation', 'Bulk Operation'),
    ]
    
    SEVERITY_LEVELS = [
        ('low', 'Low'),
        ('medium', 'Medium'),
        ('high', 'High'),
        ('critical', 'Critical'),
    ]
    
    # Core fields
    event_type = models.CharField(max_length=50, choices=EVENT_TYPES)
    severity = models.CharField(max_length=10, choices=SEVERITY_LEVELS, default='medium')
    timestamp = models.DateTimeField(auto_now_add=True)
    
    # User and session information
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL, 
        on_delete=models.SET_NULL, 
        null=True, 
        blank=True,
        related_name='audit_logs'
    )
    user_email = models.EmailField(null=True, blank=True)
    session_key = models.CharField(max_length=40, null=True, blank=True)
    ip_address = models.GenericIPAddressField(null=True, blank=True)
    user_agent = models.TextField(null=True, blank=True)
    
    # Event details
    action = models.CharField(max_length=100)
    description = models.TextField()
    resource_type = models.CharField(max_length=50, null=True, blank=True)
    resource_id = models.CharField(max_length=50, null=True, blank=True)
    
    # Additional data
    metadata = models.JSONField(default=dict, blank=True)
    request_data = models.JSONField(default=dict, blank=True)
    response_data = models.JSONField(default=dict, blank=True)
    
    # Status and outcome
    success = models.BooleanField(default=True)
    error_message = models.TextField(null=True, blank=True)
    
    # Compliance fields
    retention_date = models.DateTimeField(null=True, blank=True)
    compliance_category = models.CharField(max_length=50, null=True, blank=True)
    
    class Meta:
        db_table = 'audit_logs'
        ordering = ['-timestamp']
        indexes = [
            models.Index(fields=['event_type', 'timestamp']),
            models.Index(fields=['user', 'timestamp']),
            models.Index(fields=['severity', 'timestamp']),
            models.Index(fields=['resource_type', 'resource_id']),
        ]
    
    def __str__(self):
        return f"{self.event_type} - {self.action} - {self.timestamp}"
    
    @classmethod
    def log_event(
        cls,
        event_type: str,
        action: str,
        description: str,
        user: Optional["CustomUser"] = None,
        severity: str = 'medium',
        resource_type: Optional[str] = None,
        resource_id: Optional[str] = None,
        metadata: Optional[Dict] = None,
        request_data: Optional[Dict] = None,
        response_data: Optional[Dict] = None,
        success: bool = True,
        error_message: Optional[str] = None,
        ip_address: Optional[str] = None,
        user_agent: Optional[str] = None,
        session_key: Optional[str] = None,
        compliance_category: Optional[str] = None
    ) -> 'AuditLog':
        """
        Create an audit log entry
        """
        # Calculate retention date (default: 7 years for compliance)
        retention_date = django_timezone.now() + django_timezone.timedelta(days=2555)
        
        # Create audit log entry
        audit_entry = cls.objects.create(
            event_type=event_type,
            severity=severity,
            user=user,
            user_email=user.email if user else None,
            session_key=session_key,
            ip_address=ip_address,
            user_agent=user_agent,
            action=action,
            description=description,
            resource_type=resource_type,
            resource_id=str(resource_id) if resource_id else None,
            metadata=metadata or {},
            request_data=request_data or {},
            response_data=response_data or {},
            success=success,
            error_message=error_message,
            retention_date=retention_date,
            compliance_category=compliance_category
        )
        
        # Log to file as well
        log_data = {
            'event_type': event_type,
            'action': action,
            'description': description,
            'user_id': user.id if user else None,
            'user_email': user.email if user else None,
            'severity': severity,
            'resource_type': resource_type,
            'resource_id': resource_id,
            'success': success,
            'timestamp': audit_entry.timestamp.isoformat(),
            'ip_address': ip_address,
            'metadata': metadata or {}
        }
        
        if success:
            audit_logger.info(f"AUDIT: {json.dumps(log_data)}")
        else:
            audit_logger.error(f"AUDIT_ERROR: {json.dumps(log_data)}")
        
        return audit_entry


class AuditLogManager:
    """
    Manager class for audit logging operations
    Provides high-level methods for common audit scenarios
    """
    
    @staticmethod
    def log_payment_event(
        event_type: str,
        payment,
        user: Optional["CustomUser"] = None,
        action: str = None,
        description: str = None,
        metadata: Optional[Dict] = None,
        request_data: Optional[Dict] = None,
        response_data: Optional[Dict] = None,
        success: bool = True,
        error_message: Optional[str] = None,
        ip_address: Optional[str] = None,
        user_agent: Optional[str] = None,
        session_key: Optional[str] = None
    ) -> AuditLog:
        """Log payment-related events"""
        if not action:
            action = f"Payment {event_type.replace('_', ' ').title()}"
        
        if not description:
            description = f"Payment {event_type} for user {payment.user.email}"
        
        if not metadata:
            metadata = {}
        
        metadata.update({
            'payment_id': payment.id,
            'payment_amount': float(payment.amount),
            'payment_currency': 'USD',  # Default currency since model doesn't have currency field
            'payment_method': payment.payment_method,
            'payment_status': payment.status,
            'subscription_id': payment.subscription.id if payment.subscription else None,
            'plan_name': payment.subscription.plan.name if payment.subscription else None
        })
        
        return AuditLog.log_event(
            event_type=event_type,
            action=action,
            description=description,
            user=user,
            severity='high' if event_type in ['payment_approved', 'payment_rejected', 'payment_refunded'] else 'medium',
            resource_type='payment',
            resource_id=payment.id,
            metadata=metadata,
            request_data=request_data,
            response_data=response_data,
            success=success,
            error_message=error_message,
            ip_address=ip_address,
            user_agent=user_agent,
            session_key=session_key,
            compliance_category='payment_processing'
        )
    
    @staticmethod
    def log_subscription_event(
        event_type: str,
        subscription,
        user: Optional["CustomUser"] = None,
        action: str = None,
        description: str = None,
        metadata: Optional[Dict] = None,
        request_data: Optional[Dict] = None,
        response_data: Optional[Dict] = None,
        success: bool = True,
        error_message: Optional[str] = None,
        ip_address: Optional[str] = None,
        user_agent: Optional[str] = None,
        session_key: Optional[str] = None
    ) -> AuditLog:
        """Log subscription-related events"""
        if not action:
            action = f"Subscription {event_type.replace('_', ' ').title()}"
        
        if not description:
            description = f"Subscription {event_type} for user {subscription.user.email}"
        
        if not metadata:
            metadata = {}
        
        # Get the correct price based on payment frequency
        plan_price = float(subscription.plan.price_monthly if subscription.payment_frequency == 'monthly' else subscription.plan.price_yearly)
        
        metadata.update({
            'subscription_id': subscription.id,
            'plan_name': subscription.plan.name,
            'plan_price': plan_price,
            'payment_frequency': subscription.payment_frequency,
            'subscription_status': subscription.status,
            'start_date': subscription.start_date.isoformat() if subscription.start_date else None,
            'end_date': subscription.end_date.isoformat() if subscription.end_date else None
        })
        
        return AuditLog.log_event(
            event_type=event_type,
            action=action,
            description=description,
            user=user,
            severity='medium',
            resource_type='subscription',
            resource_id=subscription.id,
            metadata=metadata,
            request_data=request_data,
            response_data=response_data,
            success=success,
            error_message=error_message,
            ip_address=ip_address,
            user_agent=user_agent,
            session_key=session_key,
            compliance_category='subscription_management'
        )
    
    @staticmethod
    def log_admin_action(
        event_type: str,
        action: str,
        description: str,
        user: "CustomUser",
        resource_type: Optional[str] = None,
        resource_id: Optional[str] = None,
        metadata: Optional[Dict] = None,
        request_data: Optional[Dict] = None,
        response_data: Optional[Dict] = None,
        success: bool = True,
        error_message: Optional[str] = None,
        ip_address: Optional[str] = None,
        user_agent: Optional[str] = None,
        session_key: Optional[str] = None
    ) -> AuditLog:
        """Log admin actions"""
        if not metadata:
            metadata = {}
        
        metadata.update({
            'admin_user_id': user.id,
            'admin_email': user.email,
            'admin_is_superuser': user.is_superuser,
            'admin_is_staff': user.is_staff,
            'admin_groups': list(user.groups.values_list('name', flat=True)),
            'admin_permissions': list(user.get_all_permissions())
        })
        
        return AuditLog.log_event(
            event_type=event_type,
            action=action,
            description=description,
            user=user,
            severity='high',
            resource_type=resource_type,
            resource_id=resource_id,
            metadata=metadata,
            request_data=request_data,
            response_data=response_data,
            success=success,
            error_message=error_message,
            ip_address=ip_address,
            user_agent=user_agent,
            session_key=session_key,
            compliance_category='admin_operations'
        )
    
    @staticmethod
    def log_security_event(
        event_type: str,
        action: str,
        description: str,
        user: Optional["CustomUser"] = None,
        severity: str = 'high',
        metadata: Optional[Dict] = None,
        request_data: Optional[Dict] = None,
        response_data: Optional[Dict] = None,
        success: bool = False,
        error_message: Optional[str] = None,
        ip_address: Optional[str] = None,
        user_agent: Optional[str] = None,
        session_key: Optional[str] = None
    ) -> AuditLog:
        """Log security-related events"""
        if not metadata:
            metadata = {}
        
        metadata.update({
            'security_event': True,
            'threat_level': severity,
            'user_id': user.id if user else None,
            'user_email': user.email if user else None
        })
        
        return AuditLog.log_event(
            event_type=event_type,
            action=action,
            description=description,
            user=user,
            severity=severity,
            metadata=metadata,
            request_data=request_data,
            response_data=response_data,
            success=success,
            error_message=error_message,
            ip_address=ip_address,
            user_agent=user_agent,
            session_key=session_key,
            compliance_category='security'
        )
    
    @staticmethod
    def log_webhook_event(
        event_type: str,
        webhook_data: Dict,
        action: str = None,
        description: str = None,
        success: bool = True,
        error_message: Optional[str] = None,
        ip_address: Optional[str] = None,
        user_agent: Optional[str] = None
    ) -> AuditLog:
        """Log webhook events"""
        if not action:
            action = f"Webhook {event_type.replace('_', ' ').title()}"
        
        if not description:
            description = f"Webhook {event_type} received and processed"
        
        metadata = {
            'webhook_source': webhook_data.get('source', 'unknown'),
            'webhook_event_id': webhook_data.get('id'),
            'webhook_type': webhook_data.get('type'),
            'webhook_data': webhook_data
        }
        
        return AuditLog.log_event(
            event_type=event_type,
            action=action,
            description=description,
            user=None,
            severity='medium',
            metadata=metadata,
            request_data=webhook_data,
            success=success,
            error_message=error_message,
            ip_address=ip_address,
            user_agent=user_agent,
            compliance_category='webhook_processing'
        )


# Convenience functions for common audit scenarios
def log_payment_created(payment, user=None, **kwargs):
    """Log payment creation"""
    return AuditLogManager.log_payment_event(
        'payment_created', payment, user, **kwargs
    )

def log_payment_approved(payment, admin_user, **kwargs):
    """Log payment approval"""
    return AuditLogManager.log_payment_event(
        'payment_approved', payment, admin_user, **kwargs
    )

def log_payment_rejected(payment, admin_user, reason=None, **kwargs):
    """Log payment rejection"""
    metadata = kwargs.get('metadata', {})
    if reason:
        metadata['rejection_reason'] = reason
    kwargs['metadata'] = metadata
    return AuditLogManager.log_payment_event(
        'payment_rejected', payment, admin_user, **kwargs
    )

def log_payment_refunded(payment, admin_user, refund_amount=None, **kwargs):
    """Log payment refund"""
    metadata = kwargs.get('metadata', {})
    if refund_amount:
        metadata['refund_amount'] = float(refund_amount)
    kwargs['metadata'] = metadata
    return AuditLogManager.log_payment_event(
        'payment_refunded', payment, admin_user, **kwargs
    )

def log_subscription_created(subscription, user=None, **kwargs):
    """Log subscription creation"""
    return AuditLogManager.log_subscription_event(
        'subscription_created', subscription, user, **kwargs
    )

def log_subscription_updated(subscription, user=None, **kwargs):
    """Log subscription update"""
    return AuditLogManager.log_subscription_event(
        'subscription_updated', subscription, user, **kwargs
    )

def log_subscription_cancelled(subscription, user=None, **kwargs):
    """Log subscription cancellation"""
    return AuditLogManager.log_subscription_event(
        'subscription_cancelled', subscription, user, **kwargs
    )

def log_admin_login(user, ip_address=None, user_agent=None, **kwargs):
    """Log admin login"""
    return AuditLogManager.log_admin_action(
        'admin_login',
        'Admin Login',
        f'Admin user {user.email} logged in',
        user,
        ip_address=ip_address,
        user_agent=user_agent,
        **kwargs
    )

def log_admin_logout(user, ip_address=None, user_agent=None, **kwargs):
    """Log admin logout"""
    return AuditLogManager.log_admin_action(
        'admin_logout',
        'Admin Logout',
        f'Admin user {user.email} logged out',
        user,
        ip_address=ip_address,
        user_agent=user_agent,
        **kwargs
    )

def log_security_violation(description, user=None, severity='high', **kwargs):
    """Log security violation"""
    return AuditLogManager.log_security_event(
        'security_violation',
        'Security Violation',
        description,
        user,
        severity=severity,
        **kwargs
    )

def log_webhook_received(webhook_data, **kwargs):
    """Log webhook receipt"""
    return AuditLogManager.log_webhook_event(
        'webhook_received',
        webhook_data,
        **kwargs
    )

def log_webhook_processed(webhook_data, success=True, **kwargs):
    """Log webhook processing"""
    return AuditLogManager.log_webhook_event(
        'webhook_processed',
        webhook_data,
        success=success,
        **kwargs
    )
