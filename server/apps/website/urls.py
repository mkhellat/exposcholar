from django.urls import path  # pyright: ignore[reportMissingImports]
from . import views

app_name = "website"

urlpatterns = [
    path("", views.index, name="index"),
    path("about/", views.about, name="about"),
    path("contact/", views.contact, name="contact"),
    path("privacy/", views.privacy, name="privacy"),
    path("terms/", views.terms, name="terms"),
    path("search/", views.search, name="search"),
    path("marketplace/", views.marketplace, name="marketplace"),
    path("my-booths/", views.booth_list, name="booth_list"),
    path("booth/<int:pk>/", views.booth_detail, name="booth_detail"),
    path("booth/create/", views.booth_create, name="booth_create"),
    path("booth/<int:pk>/update/", views.booth_update, name="booth_update"),
    path("booth/<int:pk>/delete/", views.booth_delete, name="booth_delete"),
    path("item/<int:pk>/", views.item_detail, name="item_detail"),
    path("item/create/", views.item_create, name="item_create"),
    path("item/<int:pk>/update/", views.item_update, name="item_update"),
    path("item/<int:pk>/delete/", views.item_delete, name="item_delete"),
    path("order/create/", views.order_create, name="order_create"),
    path("order/<int:pk>/", views.order_detail, name="order_detail"),
    path("categories/ajax/", views.category_list, name="category_list"),
]