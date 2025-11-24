#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Fraud Detection module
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
Fraud detection and prevention measures for payment processing
"""
import logging
from django.utils import timezone
from django.db.models import Count, Q
from datetime import timedelta
from .models import SubscriptionPayment, Subscription
import hashlib
import ipaddress

logger = logging.getLogger(__name__)


class FraudDetection:
    """Fraud detection and prevention class"""
    
    @staticmethod
    def analyze_payment_risk(payment_data):
        """
        Analyze payment for fraud risk
        Returns risk score (0-100) and risk factors
        """
        risk_score = 0
        risk_factors = []
        
        # Check for duplicate payments
        if FraudDetection._check_duplicate_payments(payment_data):
            risk_score += 30
            risk_factors.append("Duplicate payment detected")
        
        # Check for rapid successive payments
        if FraudDetection._check_rapid_payments(payment_data):
            risk_score += 25
            risk_factors.append("Rapid successive payments")
        
        # Check for unusual amount patterns
        if FraudDetection._check_unusual_amounts(payment_data):
            risk_score += 20
            risk_factors.append("Unusual payment amount")
        
        # Check for suspicious IP patterns
        if FraudDetection._check_suspicious_ip(payment_data):
            risk_score += 15
            risk_factors.append("Suspicious IP address")
        
        # Check for high-value transactions
        if FraudDetection._check_high_value_transaction(payment_data):
            risk_score += 10
            risk_factors.append("High-value transaction")
        
        # Check for new user patterns
        if FraudDetection._check_new_user_patterns(payment_data):
            risk_score += 15
            risk_factors.append("New user with high-value payment")
        
        return {
            'risk_score': min(risk_score, 100),
            'risk_factors': risk_factors,
            'risk_level': FraudDetection._get_risk_level(risk_score)
        }
    
    @staticmethod
    def _check_duplicate_payments(payment_data):
        """Check for duplicate payments within a time window"""
        try:
            # Check for payments with same amount within 5 minutes
            time_window = timezone.now() - timedelta(minutes=5)
            
            duplicate_count = SubscriptionPayment.objects.filter(
                amount=payment_data['amount'],
                payment_date__gte=time_window,
                subscription__user__email=payment_data['user_email']
            ).count()
            
            return duplicate_count > 1
        except Exception as e:
            logger.error(f"Error checking duplicate payments: {e}")
            return False
    
    @staticmethod
    def _check_rapid_payments(payment_data):
        """Check for rapid successive payments"""
        try:
            # Check for multiple payments within 1 hour
            time_window = timezone.now() - timedelta(hours=1)
            
            rapid_count = SubscriptionPayment.objects.filter(
                subscription__user__email=payment_data['user_email'],
                payment_date__gte=time_window
            ).count()
            
            return rapid_count > 3
        except Exception as e:
            logger.error(f"Error checking rapid payments: {e}")
            return False
    
    @staticmethod
    def _check_unusual_amounts(payment_data):
        """Check for unusual payment amounts"""
        try:
            amount = payment_data['amount']
            
            # Check if amount is significantly different from plan prices
            plan = payment_data['subscription'].plan
            
            if payment_data['frequency'] == 'monthly':
                expected_amount = plan.price_monthly
            else:
                expected_amount = plan.price_yearly
            
            # Allow 10% variance
            variance_threshold = expected_amount * 0.1
            
            return abs(amount - expected_amount) > variance_threshold
        except Exception as e:
            logger.error(f"Error checking unusual amounts: {e}")
            return False
    
    @staticmethod
    def _check_suspicious_ip(payment_data):
        """Check for suspicious IP addresses"""
        try:
            ip_address = payment_data.get('ip_address')
            if not ip_address:
                return False
            
            # Check for known VPN/proxy IP ranges (simplified)
            suspicious_ranges = [
                '10.0.0.0/8',
                '172.16.0.0/12',
                '192.168.0.0/16',
                '127.0.0.0/8'
            ]
            
            for range_str in suspicious_ranges:
                if ipaddress.ip_address(ip_address) in ipaddress.ip_network(range_str):
                    return True
            
            # Check for IPs from high-risk countries (simplified)
            # In production, you'd use a more sophisticated IP geolocation service
            
            return False
        except Exception as e:
            logger.error(f"Error checking suspicious IP: {e}")
            return False
    
    @staticmethod
    def _check_high_value_transaction(payment_data):
        """Check for high-value transactions"""
        try:
            amount = payment_data['amount']
            return amount > 500.00  # Threshold for high-value transactions
        except Exception as e:
            logger.error(f"Error checking high-value transaction: {e}")
            return False
    
    @staticmethod
    def _check_new_user_patterns(payment_data):
        """Check for new user patterns"""
        try:
            user = payment_data['subscription'].user
            user_created = user.date_joined
            
            # Check if user is new (less than 7 days old)
            is_new_user = user_created > timezone.now() - timedelta(days=7)
            
            # Check if this is their first payment
            is_first_payment = not SubscriptionPayment.objects.filter(
                subscription__user=user,
                status='completed'
            ).exists()
            
            # Check if amount is high for a new user
            amount = payment_data['amount']
            is_high_amount = amount > 100.00
            
            return is_new_user and is_first_payment and is_high_amount
        except Exception as e:
            logger.error(f"Error checking new user patterns: {e}")
            return False
    
    @staticmethod
    def _get_risk_level(risk_score):
        """Get risk level based on score"""
        if risk_score >= 80:
            return 'HIGH'
        elif risk_score >= 50:
            return 'MEDIUM'
        elif risk_score >= 20:
            return 'LOW'
        else:
            return 'MINIMAL'
    
    @staticmethod
    def should_block_payment(risk_analysis):
        """Determine if payment should be blocked based on risk analysis"""
        risk_level = risk_analysis['risk_level']
        risk_score = risk_analysis['risk_score']
        
        # Block high-risk payments
        if risk_level == 'HIGH':
            return True
        
        # Block medium-risk payments with specific risk factors
        if risk_level == 'MEDIUM':
            high_risk_factors = [
                'Duplicate payment detected',
                'Rapid successive payments',
                'Suspicious IP address'
            ]
            
            for factor in risk_analysis['risk_factors']:
                if factor in high_risk_factors:
                    return True
        
        return False
    
    @staticmethod
    def log_fraud_attempt(payment_data, risk_analysis, action_taken):
        """Log fraud attempt for analysis"""
        try:
            log_data = {
                'timestamp': timezone.now(),
                'user_email': payment_data['user_email'],
                'amount': payment_data['amount'],
                'payment_method': payment_data['payment_method'],
                'risk_score': risk_analysis['risk_score'],
                'risk_level': risk_analysis['risk_level'],
                'risk_factors': risk_analysis['risk_factors'],
                'action_taken': action_taken,
                'ip_address': payment_data.get('ip_address'),
                'user_agent': payment_data.get('user_agent')
            }
            
            logger.warning(f"Fraud attempt detected: {log_data}")
            
            # In production, you might want to store this in a separate fraud log table
            # or send to a fraud detection service
            
        except Exception as e:
            logger.error(f"Error logging fraud attempt: {e}")
    
    @staticmethod
    def get_fraud_statistics(days=30):
        """Get fraud detection statistics"""
        try:
            start_date = timezone.now() - timedelta(days=days)
            
            # Count payments by risk level (this would need to be stored in the database)
            # For now, we'll return placeholder data
            
            return {
                'total_payments_analyzed': 0,
                'high_risk_payments': 0,
                'medium_risk_payments': 0,
                'low_risk_payments': 0,
                'blocked_payments': 0,
                'fraud_rate': 0.0
            }
        except Exception as e:
            logger.error(f"Error getting fraud statistics: {e}")
            return {}
    
    @staticmethod
    def create_payment_fingerprint(payment_data):
        """Create a unique fingerprint for payment analysis"""
        try:
            # Create a hash based on payment characteristics
            fingerprint_data = f"{payment_data['user_email']}:{payment_data['amount']}:{payment_data['payment_method']}"
            return hashlib.sha256(fingerprint_data.encode()).hexdigest()
        except Exception as e:
            logger.error(f"Error creating payment fingerprint: {e}")
            return None
    
    @staticmethod
    def check_payment_fingerprint(fingerprint):
        """Check if payment fingerprint has been seen before"""
        try:
            # In production, you'd store fingerprints in a database
            # For now, we'll return False (not seen before)
            return False
        except Exception as e:
            logger.error(f"Error checking payment fingerprint: {e}")
            return False
    
    @staticmethod
    def store_payment_fingerprint(fingerprint, payment_data):
        """Store payment fingerprint for future analysis"""
        try:
            # In production, you'd store this in a database
            # For now, we'll just log it
            logger.info(f"Storing payment fingerprint: {fingerprint}")
        except Exception as e:
            logger.error(f"Error storing payment fingerprint: {e}")
    
    @staticmethod
    def analyze_payment_patterns(user_email, days=30):
        """Analyze payment patterns for a specific user"""
        try:
            start_date = timezone.now() - timedelta(days=days)
            
            payments = SubscriptionPayment.objects.filter(
                subscription__user__email=user_email,
                payment_date__gte=start_date
            ).order_by('payment_date')
            
            if not payments.exists():
                return {
                    'total_payments': 0,
                    'average_amount': 0,
                    'payment_frequency': 0,
                    'risk_indicators': []
                }
            
            total_payments = payments.count()
            total_amount = sum(p.amount for p in payments)
            average_amount = total_amount / total_payments
            
            # Calculate payment frequency (payments per week)
            payment_frequency = total_payments / (days / 7)
            
            # Identify risk indicators
            risk_indicators = []
            
            if payment_frequency > 2:  # More than 2 payments per week
                risk_indicators.append("High payment frequency")
            
            if average_amount > 200:  # High average payment amount
                risk_indicators.append("High average payment amount")
            
            failed_payments = payments.filter(status='failed').count()
            if failed_payments > total_payments * 0.3:  # More than 30% failed
                risk_indicators.append("High failure rate")
            
            return {
                'total_payments': total_payments,
                'average_amount': average_amount,
                'payment_frequency': payment_frequency,
                'risk_indicators': risk_indicators
            }
            
        except Exception as e:
            logger.error(f"Error analyzing payment patterns: {e}")
            return {}
    
    @staticmethod
    def get_fraud_recommendations(risk_analysis):
        """Get recommendations based on fraud risk analysis"""
        recommendations = []
        
        risk_level = risk_analysis['risk_level']
        risk_factors = risk_analysis['risk_factors']
        
        if risk_level == 'HIGH':
            recommendations.append("Block payment and require manual review")
            recommendations.append("Contact customer for verification")
            recommendations.append("Flag account for enhanced monitoring")
        elif risk_level == 'MEDIUM':
            recommendations.append("Require additional verification")
            recommendations.append("Monitor for additional risk factors")
        elif risk_level == 'LOW':
            recommendations.append("Process payment with standard monitoring")
        else:
            recommendations.append("Process payment normally")
        
        # Specific recommendations based on risk factors
        if 'Duplicate payment detected' in risk_factors:
            recommendations.append("Check for duplicate payment processing")
        
        if 'Rapid successive payments' in risk_factors:
            recommendations.append("Implement rate limiting")
        
        if 'Suspicious IP address' in risk_factors:
            recommendations.append("Verify customer location")
        
        if 'High-value transaction' in risk_factors:
            recommendations.append("Require additional authorization")
        
        return recommendations
