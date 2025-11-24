#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Django settings module selector for ExpoScholar server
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
Django settings for ExpoScholar.

This module imports the appropriate settings based on the
DJANGO_SETTINGS_MODULE environment variable. Defaults to development
settings.
"""

import os

# Determine which settings to use
settings_module = os.environ.get(
    "DJANGO_SETTINGS_MODULE", "config.settings.development"
)

if settings_module == "config.settings.development":
    from .development import *
elif settings_module == "config.settings.production":
    from .production import *
else:
    from .development import *  # Default to development
