"""
Development settings for ExpoScholar project.

These settings are used for local development.
"""

from .base import *

# SECURITY WARNING: don't run with debug turned on in production!
DEBUG = True

ALLOWED_HOSTS = ["127.0.0.1", "localhost", "10.0.2.2"]

# Email settings (for development)
EMAIL_BACKEND = "django.core.mail.backends.console.EmailBackend"

# Development-specific apps
INSTALLED_APPS += [
    # "django_extensions",  # Temporarily commented out
    # "debug_toolbar",  # Temporarily commented out
]

# Development-specific middleware
MIDDLEWARE += [
    # "debug_toolbar.middleware.DebugToolbarMiddleware",  # Temporarily commented out
]

# Development-specific security overrides
# Override cookie security for local development (HTTP)
SESSION_COOKIE_SECURE = False  # Allow HTTP for localhost development
CSRF_COOKIE_SECURE = False  # Allow HTTP for localhost development
SESSION_COOKIE_SAMESITE = 'Lax'  # Less restrictive for development

# Debug toolbar settings
INTERNAL_IPS = [
    "127.0.0.1",
    "localhost",
]

# Debug toolbar configuration
DEBUG_TOOLBAR_CONFIG = {
    'SHOW_TOOLBAR_CALLBACK': lambda request: (
        DEBUG and 
        request.META.get('REMOTE_ADDR') in INTERNAL_IPS and
        request.user.is_authenticated and
        (request.user.is_staff or request.user.is_superuser)
    ),
}

# Logging configuration for development
LOGGING = {
    "version": 1,
    "disable_existing_loggers": False,
    "handlers": {
        "console": {
            "class": "logging.StreamHandler",
        },
    },
    "root": {
        "handlers": ["console"],
        "level": "INFO",
    },
    "loggers": {
        "django": {
            "handlers": ["console"],
            "level": "INFO",
            "propagate": False,
        },
    },
}
