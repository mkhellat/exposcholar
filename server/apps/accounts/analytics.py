#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Analytics module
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
Payment analytics and reporting functionality
"""
from django.db.models import Count, Sum, Avg, Q, F, Max  # pyright: ignore[reportMissingImports]
from django.utils import timezone  # pyright: ignore[reportMissingImports]
from datetime import timedelta
from decimal import Decimal
from .models import SubscriptionPayment, Subscription, SubscriptionPlan


class PaymentAnalytics:
    """Payment analytics and reporting class"""
    
    @staticmethod
    def get_payment_summary(start_date=None, end_date=None):
        """Get payment summary statistics"""
        if not start_date:
            start_date = timezone.now() - timedelta(days=30)
        if not end_date:
            end_date = timezone.now()
        
        payments = SubscriptionPayment.objects.filter(
            payment_date__range=[start_date, end_date]
        )
        
        return {
            'total_payments': payments.count(),
            'total_amount': payments.aggregate(Sum('amount'))['amount__sum'] or 0,
            'average_amount': payments.aggregate(Avg('amount'))['amount__avg'] or 0,
            'successful_payments': payments.filter(status__in=['completed', 'approved']).count(),
            'failed_payments': payments.filter(status='failed').count(),
            'pending_payments': payments.filter(status='pending').count(),
            'refunded_payments': payments.filter(status='refunded').count(),
            'total_refunded': payments.aggregate(Sum('refund_amount'))['refund_amount__sum'] or 0,
        }
    
    @staticmethod
    def get_payment_method_breakdown(start_date=None, end_date=None):
        """Get payment method breakdown"""
        if not start_date:
            start_date = timezone.now() - timedelta(days=30)
        if not end_date:
            end_date = timezone.now()
        
        payments = SubscriptionPayment.objects.filter(
            payment_date__range=[start_date, end_date]
        )
        
        breakdown = payments.values('payment_method').annotate(
            count=Count('id'),
            total_amount=Sum('amount')
        ).order_by('-count')
        
        return list(breakdown)
    
    @staticmethod
    def get_subscription_plan_breakdown(start_date=None, end_date=None):
        """Get subscription plan breakdown"""
        if not start_date:
            start_date = timezone.now() - timedelta(days=30)
        if not end_date:
            end_date = timezone.now()
        
        payments = SubscriptionPayment.objects.filter(
            payment_date__range=[start_date, end_date],
            status__in=['completed', 'approved']
        )
        
        breakdown = payments.values(
            'subscription__plan__name'
        ).annotate(
            count=Count('id'),
            total_amount=Sum('amount')
        ).order_by('-count')
        
        return list(breakdown)
    
    @staticmethod
    def get_daily_payment_trends(days=30):
        """Get daily payment trends"""
        end_date = timezone.now()
        start_date = end_date - timedelta(days=days)
        
        payments = SubscriptionPayment.objects.filter(
            payment_date__range=[start_date, end_date]
        )
        
        trends = payments.extra(
            select={'day': 'date(payment_date)'}
        ).values('day').annotate(
            count=Count('id'),
            total_amount=Sum('amount')
        ).order_by('day')
        
        return list(trends)
    
    @staticmethod
    def get_payment_success_rates(start_date=None, end_date=None):
        """Get payment success rates by method"""
        if not start_date:
            start_date = timezone.now() - timedelta(days=30)
        if not end_date:
            end_date = timezone.now()
        
        payments = SubscriptionPayment.objects.filter(
            payment_date__range=[start_date, end_date]
        )
        
        success_rates = []
        for method in ['stripe', 'paypal', 'wire_transfer']:
            method_payments = payments.filter(payment_method=method)
            total = method_payments.count()
            successful = method_payments.filter(status__in=['completed', 'approved']).count()
            
            if total > 0:
                success_rate = (successful / total) * 100
            else:
                success_rate = 0
            
            success_rates.append({
                'payment_method': method,
                'total_payments': total,
                'successful_payments': successful,
                'success_rate': round(success_rate, 2)
            })
        
        return success_rates
    
    @staticmethod
    def get_revenue_metrics(start_date=None, end_date=None):
        """Get revenue metrics"""
        if not start_date:
            start_date = timezone.now() - timedelta(days=30)
        if not end_date:
            end_date = timezone.now()
        
        payments = SubscriptionPayment.objects.filter(
            payment_date__range=[start_date, end_date],
            status__in=['completed', 'approved']
        )
        
        # Monthly recurring revenue (MRR)
        monthly_payments = payments.filter(
            subscription__payment_frequency='monthly'
        )
        mrr = monthly_payments.aggregate(Sum('amount'))['amount__sum'] or 0
        
        # Annual recurring revenue (ARR)
        yearly_payments = payments.filter(
            subscription__payment_frequency='yearly'
        )
        arr = yearly_payments.aggregate(Sum('amount'))['amount__sum'] or 0
        
        # Total revenue
        total_revenue = payments.aggregate(Sum('amount'))['amount__sum'] or 0
        
        return {
            'monthly_recurring_revenue': mrr,
            'annual_recurring_revenue': arr,
            'total_revenue': total_revenue,
            'average_revenue_per_payment': payments.aggregate(Avg('amount'))['amount__avg'] or 0
        }
    
    @staticmethod
    def get_subscription_metrics():
        """Get subscription metrics"""
        active_subscriptions = Subscription.objects.filter(status='active')
        expired_subscriptions = Subscription.objects.filter(status='expired')
        pending_subscriptions = Subscription.objects.filter(status='pending')
        
        # Plan distribution
        plan_distribution = active_subscriptions.values(
            'plan__name'
        ).annotate(
            count=Count('id')
        ).order_by('-count')
        
        # Churn rate (simplified)
        total_subscriptions = Subscription.objects.count()
        churned_subscriptions = expired_subscriptions.count()
        churn_rate = (churned_subscriptions / total_subscriptions * 100) if total_subscriptions > 0 else 0
        
        return {
            'active_subscriptions': active_subscriptions.count(),
            'expired_subscriptions': expired_subscriptions.count(),
            'pending_subscriptions': pending_subscriptions.count(),
            'plan_distribution': list(plan_distribution),
            'churn_rate': round(churn_rate, 2)
        }
    
    @staticmethod
    def get_top_customers(limit=10):
        """Get top customers by payment amount"""
        customers = SubscriptionPayment.objects.filter(
            status__in=['completed', 'approved']
        ).values(
            'subscription__user__email',
            'subscription__user__first_name',
            'subscription__user__last_name'
        ).annotate(
            total_paid=Sum('amount'),
            payment_count=Count('id'),
            last_payment_date=Max('payment_date')
        ).order_by('-total_paid')[:limit]
        
        # Calculate average payment for each customer and filter out empty/unknown customers
        customer_list = []
        for customer in customers:
            customer_dict = dict(customer)
            email = customer_dict.get('subscription__user__email', '').strip()
            first_name = customer_dict.get('subscription__user__first_name', '').strip()
            last_name = customer_dict.get('subscription__user__last_name', '').strip()
            
            # Skip customers with no email or empty names
            if not email or email.lower() in ['', 'unknown', 'none', 'null']:
                continue
            
            # Create clean customer data with template-expected field names
            clean_customer = {
                'user__email': email,
                'user__first_name': first_name,
                'user__last_name': last_name,
                'total_paid': float(customer_dict.get('total_paid', 0) or 0),
                'payment_count': customer_dict.get('payment_count', 0) or 0,
                'last_payment_date': customer_dict.get('last_payment_date')
            }
            
            if clean_customer['payment_count'] > 0:
                clean_customer['average_payment'] = clean_customer['total_paid'] / clean_customer['payment_count']
            else:
                clean_customer['average_payment'] = 0
                
            customer_list.append(clean_customer)
        
        return customer_list

    def get_revenue_analytics(self, date_from, date_to):
        """Get comprehensive revenue analytics for a date range"""
        payments = SubscriptionPayment.objects.filter(
            status__in=['completed', 'approved'],
            payment_date__gte=date_from,
            payment_date__lte=date_to
        )
        
        total_revenue = payments.aggregate(total=Sum('amount'))['total'] or 0
        total_payments = payments.count()
        average_payment = total_revenue / total_payments if total_payments > 0 else 0
        
        # Calculate growth rate (simplified)
        previous_period_start = date_from - (date_to - date_from)
        previous_payments = SubscriptionPayment.objects.filter(
            status__in=['completed', 'approved'],
            payment_date__gte=previous_period_start,
            payment_date__lt=date_from
        )
        previous_revenue = previous_payments.aggregate(total=Sum('amount'))['total'] or 0
        
        if previous_revenue > 0:
            growth_rate = ((total_revenue - previous_revenue) / previous_revenue) * 100
        elif total_revenue > 0:
            # If we have current revenue but no previous revenue, it's new data
            growth_rate = "New"  # Indicate this is new data, not 0% growth
        else:
            # No revenue in either period
            growth_rate = 0
        
        return {
            'total_revenue': total_revenue,
            'total_payments': total_payments,
            'average_payment': average_payment,
            'growth_rate': growth_rate,
        }

    def get_monthly_revenue_trends(self):
        """Get monthly revenue trends for the last 12 months"""
        from django.utils import timezone  # pyright: ignore[reportMissingImports]
        from datetime import timedelta
        
        trends = []
        now = timezone.now()
        
        for i in range(12):
            month_start = now.replace(day=1, hour=0, minute=0, second=0, microsecond=0) - timedelta(days=30*i)
            month_end = month_start + timedelta(days=30)
            
            revenue = SubscriptionPayment.objects.filter(
                status__in=['completed', 'approved'],
                payment_date__gte=month_start,
                payment_date__lt=month_end
            ).aggregate(total=Sum('amount'))['total'] or 0
            
            trends.append({
                'month': month_start.strftime('%Y-%m'),
                'revenue': revenue,
            })
        
        return list(reversed(trends))

    def get_revenue_by_plan(self):
        """Get revenue breakdown by subscription plan"""
        plans = SubscriptionPayment.objects.filter(
            status__in=['completed', 'approved']
        ).values(
            'subscription__plan__name'
        ).annotate(
            total_revenue=Sum('amount'),
            payment_count=Count('id')
        ).order_by('-total_revenue')
        
        # Calculate average revenue for each plan and filter out empty/unknown plans
        plan_list = []
        for plan in plans:
            plan_dict = dict(plan)
            plan_name = plan_dict.get('subscription__plan__name', '').strip()
            
            # Skip plans with no name or empty names
            if not plan_name or plan_name.lower() in ['', 'unknown', 'none', 'null']:
                continue
            
            # Create clean plan data
            clean_plan = {
                'plan_name': plan_name,
                'total_revenue': float(plan_dict.get('total_revenue', 0) or 0),
                'payment_count': plan_dict.get('payment_count', 0) or 0
            }
            
            if clean_plan['payment_count'] > 0:
                clean_plan['average_revenue'] = clean_plan['total_revenue'] / clean_plan['payment_count']
            else:
                clean_plan['average_revenue'] = 0
                
            plan_list.append(clean_plan)
        
        return plan_list

    def get_daily_revenue_trends(self, date_from, date_to):
        """Get daily revenue trends for a specific period"""
        from django.db.models.functions import TruncDate  # pyright: ignore[reportMissingImports]
        
        trends = SubscriptionPayment.objects.filter(
            status__in=['completed', 'approved'],
            payment_date__gte=date_from,
            payment_date__lte=date_to
        ).annotate(
            day=TruncDate('payment_date')
        ).values('day').annotate(
            total_amount=Sum('amount')
        ).order_by('day')
        
        return list(trends)

    def get_tax_analytics(self, date_from, date_to):
        """Get tax-related analytics for a date range"""
        # For now, return mock data since we don't have tax fields in the model
        # In a real implementation, you'd have tax fields in your payment model
        payments = SubscriptionPayment.objects.filter(
            status__in=['completed', 'approved'],
            payment_date__gte=date_from,
            payment_date__lte=date_to
        )
        
        total_revenue = payments.aggregate(total=Sum('amount'))['total'] or 0
        
        # Mock tax calculation (assuming 10% tax rate)
        tax_rate = Decimal('0.10')
        total_tax_collected = total_revenue * tax_rate
        total_taxable_revenue = total_revenue
        average_tax_rate = float(tax_rate * 100)
        tax_exempt_amount = Decimal('0')  # No tax-exempt transactions in this mock
        
        return {
            'total_tax_collected': total_tax_collected,
            'total_taxable_revenue': total_taxable_revenue,
            'average_tax_rate': average_tax_rate,
            'tax_exempt_amount': tax_exempt_amount,
        }

    def get_monthly_tax_breakdown(self):
        """Get monthly tax breakdown for the last 12 months"""
        from django.utils import timezone  # pyright: ignore[reportMissingImports]
        from datetime import timedelta
        
        breakdown = []
        now = timezone.now()
        
        for i in range(12):
            month_start = now.replace(day=1, hour=0, minute=0, second=0, microsecond=0) - timedelta(days=30*i)
            month_end = month_start + timedelta(days=30)
            
            revenue = SubscriptionPayment.objects.filter(
                status__in=['completed', 'approved'],
                payment_date__gte=month_start,
                payment_date__lt=month_end
            ).aggregate(total=Sum('amount'))['total'] or 0
            
            tax_collected = revenue * Decimal('0.10')  # 10% tax rate
            
            breakdown.append({
                'month': month_start.strftime('%Y-%m'),
                'tax_collected': tax_collected,
                'revenue': revenue,
            })
        
        return list(reversed(breakdown))

    def get_tax_by_country(self):
        """Get tax breakdown by country"""
        # Mock data since we don't have country fields in the payment model
        return [
            {'country': 'United States', 'tax_collected': 1500.00, 'revenue': 15000.00, 'tax_rate': 10.0},
            {'country': 'Canada', 'tax_collected': 800.00, 'revenue': 8000.00, 'tax_rate': 10.0},
            {'country': 'United Kingdom', 'tax_collected': 600.00, 'revenue': 6000.00, 'tax_rate': 10.0},
        ]

    def get_tax_exempt_transactions(self):
        """Get tax-exempt transactions"""
        # Mock data - no tax-exempt transactions in this implementation
        return []

    def get_quarterly_tax_summary(self):
        """Get quarterly tax summary"""
        from django.utils import timezone  # pyright: ignore[reportMissingImports]
        from datetime import timedelta
        
        summary = []
        now = timezone.now()
        
        for quarter in range(4):
            quarter_start = now.replace(month=quarter*3+1, day=1, hour=0, minute=0, second=0, microsecond=0)
            quarter_end = quarter_start + timedelta(days=90)
            
            revenue = SubscriptionPayment.objects.filter(
                status__in=['completed', 'approved'],
                payment_date__gte=quarter_start,
                payment_date__lt=quarter_end
            ).aggregate(total=Sum('amount'))['total'] or 0
            
            tax_collected = revenue * Decimal('0.10')  # 10% tax rate
            tax_rate = 10.0  # 10% tax rate
            
            summary.append({
                'quarter': f'Q{quarter+1}',
                'tax_collected': tax_collected,
                'revenue': revenue,
                'tax_rate': tax_rate,
            })
        
        return summary

    def get_tax_compliance_status(self):
        """Get tax compliance status"""
        # Mock compliance status
        return {
            'status': 'compliant',
            'last_filing': '2024-01-15',
            'next_filing_due': '2024-04-15',
            'outstanding_issues': 0,
        }
    
    @staticmethod
    def get_payment_failure_analysis(start_date=None, end_date=None):
        """Get payment failure analysis"""
        if not start_date:
            start_date = timezone.now() - timedelta(days=30)
        if not end_date:
            end_date = timezone.now()
        
        failed_payments = SubscriptionPayment.objects.filter(
            payment_date__range=[start_date, end_date],
            status='failed'
        )
        
        failure_reasons = failed_payments.values('admin_notes').annotate(
            count=Count('id')
        ).order_by('-count')
        
        return {
            'total_failures': failed_payments.count(),
            'failure_reasons': list(failure_reasons),
            'failure_rate_by_method': failed_payments.values('payment_method').annotate(
                count=Count('id')
            ).order_by('-count')
        }
    
    @staticmethod
    def get_comprehensive_report(start_date=None, end_date=None):
        """Get comprehensive payment analytics report"""
        if not start_date:
            start_date = timezone.now() - timedelta(days=30)
        if not end_date:
            end_date = timezone.now()
        
        return {
            'period': {
                'start_date': start_date,
                'end_date': end_date
            },
            'payment_summary': PaymentAnalytics.get_payment_summary(start_date, end_date),
            'payment_method_breakdown': PaymentAnalytics.get_payment_method_breakdown(start_date, end_date),
            'subscription_plan_breakdown': PaymentAnalytics.get_subscription_plan_breakdown(start_date, end_date),
            'daily_trends': PaymentAnalytics.get_daily_payment_trends(30),
            'success_rates': PaymentAnalytics.get_payment_success_rates(start_date, end_date),
            'revenue_metrics': PaymentAnalytics.get_revenue_metrics(start_date, end_date),
            'subscription_metrics': PaymentAnalytics.get_subscription_metrics(),
            'top_customers': PaymentAnalytics.get_top_customers(),
            'failure_analysis': PaymentAnalytics.get_payment_failure_analysis(start_date, end_date),
            'refund_analysis': PaymentAnalytics.get_refund_analysis(start_date, end_date)
        }
    
    @staticmethod
    def get_refund_analysis(start_date=None, end_date=None):
        """Get refund analysis and statistics"""
        if not start_date:
            start_date = timezone.now() - timedelta(days=30)
        if not end_date:
            end_date = timezone.now()
        
        # Get all payments with refunds in the period
        refunded_payments = SubscriptionPayment.objects.filter(
            refund_date__range=[start_date, end_date]
        ).exclude(refund_amount__isnull=True)
        
        # Get refund statistics
        total_refunds = refunded_payments.count()
        total_refunded_amount = refunded_payments.aggregate(Sum('refund_amount'))['refund_amount__sum'] or 0
        average_refund = refunded_payments.aggregate(Avg('refund_amount'))['refund_amount__avg'] or 0
        
        # Get refund reasons breakdown
        refund_reasons = {}
        for payment in refunded_payments:
            reason = 'Unknown'
            if payment.refund_reason:
                reason = payment.refund_reason.split(':')[0] if ':' in payment.refund_reason else payment.refund_reason
            refund_reasons[reason] = refund_reasons.get(reason, 0) + 1
        
        # Get refund method breakdown
        refund_methods = refunded_payments.values('payment_method').annotate(
            count=Count('id'),
            total_amount=Sum('refund_amount')
        ).order_by('-count')
        
        # Get full vs partial refunds
        full_refunds = refunded_payments.filter(
            refund_amount=F('amount')
        ).count()
        partial_refunds = total_refunds - full_refunds
        
        # Get refund trends (daily)
        daily_refunds = []
        # Convert to date if datetime objects
        from django.utils import timezone as tz  # pyright: ignore[reportMissingImports]
        if hasattr(start_date, 'date'):
            current_date = start_date.date()
            end_date_obj = end_date.date()
        else:
            current_date = start_date
            end_date_obj = end_date
            
        while current_date <= end_date_obj:
            day_refunds = refunded_payments.filter(
                refund_date__date=current_date
            ).aggregate(
                count=Count('id'),
                amount=Sum('refund_amount')
            )
            daily_refunds.append({
                'date': current_date.isoformat(),
                'count': day_refunds['count'] or 0,
                'amount': float(day_refunds['amount'] or 0)
            })
            current_date += timedelta(days=1)
        
        return {
            'total_refunds': total_refunds,
            'total_refunded_amount': float(total_refunded_amount),
            'average_refund': float(average_refund),
            'refund_reasons': refund_reasons,
            'refund_methods': list(refund_methods),
            'full_refunds': full_refunds,
            'partial_refunds': partial_refunds,
            'daily_refunds': daily_refunds,
            'refund_rate': (total_refunds / max(1, SubscriptionPayment.objects.filter(
                payment_date__range=[start_date, end_date],
                status__in=['completed', 'approved']
            ).count())) * 100
        }
