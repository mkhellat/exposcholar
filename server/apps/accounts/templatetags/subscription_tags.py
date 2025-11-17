from django import template
from apps.accounts.models import SubscriptionPlan

register = template.Library()


@register.filter
def get_plan(value):
    """
    Template filter to get a subscription plan object by ID or directly from a SubscriptionPlan object.
    Usage: {{ plan_id|get_plan }} or {{ plan_obj|get_plan }}
    """
    try:
        # If it's already a SubscriptionPlan object, just return it
        if isinstance(value, SubscriptionPlan):
            return value

        # If it's an integer or a string that can be converted to an integer
        if isinstance(value, int) or (isinstance(value, str) and value.isdigit()):
            plan_id = int(value)
            return SubscriptionPlan.objects.get(id=plan_id)

        return None
    except (SubscriptionPlan.DoesNotExist, ValueError, TypeError, AttributeError):
        # Print debugging info
        print(f"Could not find plan from value: {value}, type: {type(value)}")
        return None