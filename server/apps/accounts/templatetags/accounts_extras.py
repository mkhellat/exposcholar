from django import template
from django.db.models import Count, Sum

register = template.Library()


@register.filter
def mul(value, arg):
    """Multiply the value by the argument"""
    try:
        return float(value) * float(arg)
    except (ValueError, TypeError):
        return 0


@register.filter
def subtract(value, arg):
    """Subtract the argument from the value"""
    try:
        return float(value) - float(arg)
    except (ValueError, TypeError):
        return 0


@register.filter
def count_related_items(user):
    """Count all items related to a user through booths"""
    from apps.exposcholar.models import Item

    return Item.objects.filter(booth__user=user).count()
