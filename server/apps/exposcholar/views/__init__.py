"""
Views for the ExpoScholar application.
Organized into separate modules for better maintainability.
"""

from .booth_views import (booth_create, booth_delete, booth_detail,
                          booth_list, booth_update)
from .category_views import (category_create, category_delete, category_list,
                              category_update)
from .contact_views import contact_create, contact_delete, contact_update
from .country_views import country_add, country_delete, country_edit, country_list
from .item_views import (item_create, item_delete, item_detail,
                         item_public_detail, item_remove_from_orders,
                         item_update)
from .order_views import (add_to_order, get_open_orders, order_add_items,
                          order_create, order_delete, order_detail,
                          order_finalize, order_list, order_remove_item,
                          order_toggle_status, order_update)
from .search_views import marketplace, search, shipping_calculator

__all__ = [
    # Booth views
    'booth_list',
    'booth_create',
    'booth_detail',
    'booth_update',
    'booth_delete',
    # Category views
    'category_list',
    'category_create',
    'category_update',
    'category_delete',
    # Contact views
    'contact_create',
    'contact_update',
    'contact_delete',
    # Country views
    'country_list',
    'country_add',
    'country_edit',
    'country_delete',
    # Item views
    'item_create',
    'item_detail',
    'item_update',
    'item_remove_from_orders',
    'item_delete',
    'item_public_detail',
    # Order views
    'order_list',
    'order_create',
    'order_detail',
    'order_update',
    'order_delete',
    'order_add_items',
    'order_remove_item',
    'order_finalize',
    'order_toggle_status',
    'get_open_orders',
    'add_to_order',
    # Search views
    'search',
    'marketplace',
    'shipping_calculator',
]

