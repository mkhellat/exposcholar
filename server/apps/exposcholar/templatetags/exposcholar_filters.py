from django import template

register = template.Library()


@register.filter
def div(value, arg):
    try:
        return float(value) / float(arg)
    except (ValueError, TypeError, ZeroDivisionError):
        return None


@register.filter
def abs_filter(value):
    try:
        return abs(float(value))
    except (ValueError, TypeError):
        return None
