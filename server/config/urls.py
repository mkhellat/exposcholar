#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# URL routing configuration for ExpoScholar server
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
URL configuration for ExpoScholar.

The `urlpatterns` list routes URLs to views. For more information
please see: https://docs.djangoproject.com/en/5.2/topics/http/urls/
"""

from django.conf import settings  # pyright: ignore[reportMissingImports]
from django.conf.urls.static import static  # pyright: ignore[reportMissingImports]
from django.contrib import admin  # pyright: ignore[reportMissingImports]
from django.urls import include, path  # pyright: ignore[reportMissingImports]
from django.views.generic import RedirectView  # pyright: ignore[reportMissingImports]

urlpatterns = [
    path("admin/", admin.site.urls),
    path("accounts/", include("apps.accounts.urls")),
    path("exposcholar/", include("apps.exposcholar.urls")),
    path("api/v1/", include("apps.exposcholar.api_urls")),
    path("", include("apps.website.urls")),
    # Favicon redirect
    path("favicon.ico", RedirectView.as_view(url="/static/pwa/favicon.ico", permanent=True)),
]

# Add debug toolbar URLs for development (only if installed)
if settings.DEBUG and 'debug_toolbar' in getattr(settings, 'INSTALLED_APPS', []):
    try:
        import debug_toolbar  # type: ignore
        urlpatterns = [
            path("__debug__/", include(debug_toolbar.urls)),
        ] + urlpatterns
    except Exception:
        # If debug_toolbar is not available, skip adding its URLs
        pass

# Add media and static file serving for development
if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
    urlpatterns += static(settings.STATIC_URL, document_root=settings.STATIC_ROOT)
