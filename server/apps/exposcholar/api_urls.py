#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Api Urls module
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

from django.urls import path
from rest_framework_simplejwt.views import (TokenObtainPairView,
                                            TokenRefreshView)

from .api_views import (BoothCreateView, BoothImageCreateView,
                        BoothImageDeleteView, BoothImageSetPrimaryView,
                        BoothListView, BoothUpdateView, BoothVideoCreateView,
                        BoothVideoDeleteView, BoothVideoSetPrimaryView,
                        CountryListView, ItemCreateView, ItemImageCreateView,
                        ItemImageDeleteView, ItemImageSetPrimaryView,
                        ItemListView, ItemUpdateView, HealthView)

app_name = "exposcholar_api"

urlpatterns = [
    # Health check
    path("health/", HealthView.as_view(), name="health"),
    # Auth
    path("token/", TokenObtainPairView.as_view(), name="token_obtain_pair"),
    path("token/refresh/", TokenRefreshView.as_view(), name="token_refresh"),
    # Countries
    path("countries/", CountryListView.as_view(), name="country_list_api"),
    # Booths and Items
    path("booths/", BoothCreateView.as_view(), name="booth_create_api"),
    path("booths/<int:booth_pk>/", BoothUpdateView.as_view(), name="booth_update_api"),
    path("booths/list/", BoothListView.as_view(), name="booth_list_api"),
    path(
        "booths/<int:booth_pk>/items/", ItemCreateView.as_view(), name="item_create_api"
    ),
    path(
        "booths/<int:booth_pk>/items/<int:item_pk>/",
        ItemUpdateView.as_view(),
        name="item_update_api",
    ),
    path(
        "booths/<int:booth_pk>/items/list/",
        ItemListView.as_view(),
        name="item_list_api",
    ),
    # Item Images
    path(
        "booths/<int:booth_pk>/items/<int:item_pk>/images/",
        ItemImageCreateView.as_view(),
        name="item_image_create_api",
    ),
    path(
        "booths/<int:booth_pk>/items/<int:item_pk>/images/<int:image_pk>/",
        ItemImageDeleteView.as_view(),
        name="item_image_delete_api",
    ),
    path(
        "booths/<int:booth_pk>/items/<int:item_pk>/images/<int:image_pk>/set-primary/",
        ItemImageSetPrimaryView.as_view(),
        name="item_image_set_primary_api",
    ),
    # Booth Images
    path(
        "booths/<int:booth_pk>/images/",
        BoothImageCreateView.as_view(),
        name="booth_image_create_api",
    ),
    path(
        "booths/<int:booth_pk>/images/<int:image_pk>/",
        BoothImageDeleteView.as_view(),
        name="booth_image_delete_api",
    ),
    path(
        "booths/<int:booth_pk>/images/<int:image_pk>/set-primary/",
        BoothImageSetPrimaryView.as_view(),
        name="booth_image_set_primary_api",
    ),
    # Booth Videos
    path(
        "booths/<int:booth_pk>/videos/",
        BoothVideoCreateView.as_view(),
        name="booth_video_create_api",
    ),
    path(
        "booths/<int:booth_pk>/videos/<int:video_pk>/",
        BoothVideoDeleteView.as_view(),
        name="booth_video_delete_api",
    ),
    path(
        "booths/<int:booth_pk>/videos/<int:video_pk>/set-primary/",
        BoothVideoSetPrimaryView.as_view(),
        name="booth_video_set_primary_api",
    ),
]
