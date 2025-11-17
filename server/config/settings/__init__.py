"""
Django settings for ExpoScholar project.

This module imports the appropriate settings based on the DJANGO_SETTINGS_MODULE
environment variable. Defaults to development settings.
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
