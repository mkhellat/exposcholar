#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Base Django settings for ExpoScholar server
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
Base Django settings for ExpoScholar.

This file contains common settings that are shared across all
environments.
"""

import os
from pathlib import Path

# Build paths inside the project like this: BASE_DIR / 'subdir'.
BASE_DIR = Path(__file__).resolve().parent.parent.parent

# SECURITY WARNING: keep the secret key used in production secret!
SECRET_KEY = os.environ.get(
    "SECRET_KEY", "django-insecure-$15*!xuck9ye5v%n4&^y#pp1ak0y&$zyu=&g6h5a-inx1t3g0a"
)

# Application definition
DJANGO_APPS = [
    "django.contrib.admin",
    "django.contrib.auth",
    "django.contrib.contenttypes",
    "django.contrib.sessions",
    "django.contrib.messages",
    "django.contrib.staticfiles",
]

# Session configuration
SESSION_ENGINE = 'apps.accounts.custom_session_backend'

THIRD_PARTY_APPS = [
    "rest_framework",
    "rest_framework_simplejwt",
    "django_cleanup.apps.CleanupConfig",
]

LOCAL_APPS = [
    "apps.accounts.apps.AccountsConfig",
    "apps.website.apps.WebsiteConfig",
    "apps.exposcholar.apps.ExposcholarConfig",
]

INSTALLED_APPS = DJANGO_APPS + THIRD_PARTY_APPS + LOCAL_APPS

MIDDLEWARE = [
    "django.middleware.security.SecurityMiddleware",
    "django.contrib.sessions.middleware.SessionMiddleware",
    "django.middleware.common.CommonMiddleware",
    "django.middleware.csrf.CsrfViewMiddleware",
    "django.contrib.auth.middleware.AuthenticationMiddleware",
    "django.contrib.messages.middleware.MessageMiddleware",
    "django.middleware.clickjacking.XFrameOptionsMiddleware",
    "apps.accounts.session_management.SessionSecurityMiddleware",
    "apps.accounts.sanitization_middleware.InputSanitizationMiddleware",
    "apps.accounts.sanitization_middleware.PaymentSanitizationMiddleware",
    "apps.accounts.sanitization_middleware.AdminSanitizationMiddleware",
    "apps.accounts.sanitization_middleware.SuspiciousActivityMiddleware",
]

ROOT_URLCONF = "config.urls"

TEMPLATES = [
    {
        "BACKEND": "django.template.backends.django.DjangoTemplates",
        "DIRS": [BASE_DIR / "templates"],
        "APP_DIRS": True,
        "OPTIONS": {
            "context_processors": [
                "django.template.context_processors.request",
                "django.contrib.auth.context_processors.auth",
                "django.contrib.messages.context_processors.messages",
            ],
        },
    },
]

WSGI_APPLICATION = "config.wsgi.application"

# Database
# https://docs.djangoproject.com/en/5.2/ref/settings/#databases
DATABASES = {
    "default": {
        "ENGINE": "django.db.backends.sqlite3",
        "NAME": BASE_DIR / "db.sqlite3",
    }
}

# Password validation
# https://docs.djangoproject.com/en/5.2/ref/settings/#auth-password-validators
AUTH_PASSWORD_VALIDATORS = [
    {
        "NAME": "django.contrib.auth.password_validation.UserAttributeSimilarityValidator",
    },
    {
        "NAME": "django.contrib.auth.password_validation.MinimumLengthValidator",
    },
    {
        "NAME": "django.contrib.auth.password_validation.CommonPasswordValidator",
    },
    {
        "NAME": "django.contrib.auth.password_validation.NumericPasswordValidator",
    },
]

# Internationalization
# https://docs.djangoproject.com/en/5.2/topics/i18n/
LANGUAGE_CODE = "en-us"
TIME_ZONE = "UTC"
USE_I18N = True
USE_TZ = True

# Static files (CSS, JavaScript, Images)
# https://docs.djangoproject.com/en/5.2/howto/static-files/
STATIC_URL = "static/"
STATIC_ROOT = BASE_DIR / "staticfiles"

# Media files configuration
MEDIA_URL = "/media/"
MEDIA_ROOT = BASE_DIR / "media"

# Default primary key field type
# https://docs.djangoproject.com/en/5.2/ref/settings/#default-auto-field
DEFAULT_AUTO_FIELD = "django.db.models.BigAutoField"

# Custom user model
AUTH_USER_MODEL = "accounts.CustomUser"

# Authentication URLs
LOGIN_REDIRECT_URL = "website:index"
LOGOUT_REDIRECT_URL = "website:index"
LOGIN_URL = "accounts:login"

# Messages
from django.contrib.messages import constants as messages  # pyright: ignore[reportMissingImports]

MESSAGE_TAGS = {
    messages.DEBUG: "secondary",
    messages.INFO: "info",
    messages.SUCCESS: "success",
    messages.WARNING: "warning",
    messages.ERROR: "danger",
}

# Django REST Framework settings
REST_FRAMEWORK = {
    "DEFAULT_AUTHENTICATION_CLASSES": (
        "rest_framework_simplejwt.authentication.JWTAuthentication",
    ),
    "DEFAULT_PERMISSION_CLASSES": ("rest_framework.permissions.IsAuthenticated",),
}

# SimpleJWT defaults
from datetime import timedelta

SIMPLE_JWT = {
    # Extended for large file uploads and bulk sync operations
    # Matches nginx 24-hour timeout for seamless mobile app operations
    "ACCESS_TOKEN_LIFETIME": timedelta(hours=24),  # Extended to 24 hours for long uploads
    "REFRESH_TOKEN_LIFETIME": timedelta(days=30),   # Refresh tokens valid for 30 days
    "AUTH_HEADER_TYPES": ("Bearer",),
}

# Payment Gateway Settings
# Stripe Configuration
STRIPE_PUBLISHABLE_KEY = os.environ.get('STRIPE_PUBLISHABLE_KEY', 'pk_test_your_publishable_key_here')
STRIPE_SECRET_KEY = os.environ.get('STRIPE_SECRET_KEY', 'sk_test_your_secret_key_here')

# PayPal Configuration
PAYPAL_CLIENT_ID = os.environ.get('PAYPAL_CLIENT_ID', 'your_paypal_client_id_here')
PAYPAL_CLIENT_SECRET = os.environ.get('PAYPAL_CLIENT_SECRET', 'your_paypal_client_secret_here')
PAYPAL_MODE = os.environ.get('PAYPAL_MODE', 'sandbox')  # 'sandbox' or 'live'

# Base URL for payment redirects
BASE_URL = os.environ.get('BASE_URL', 'http://localhost:8000')

# Payment Security Settings
PAYMENT_WEBHOOK_SECRET = os.environ.get('PAYMENT_WEBHOOK_SECRET', '')
PAYMENT_FRAUD_DETECTION = os.environ.get('PAYMENT_FRAUD_DETECTION', 'True').lower() == 'true'
PAYMENT_MAX_AMOUNT = float(os.environ.get('PAYMENT_MAX_AMOUNT', '10000.00'))

# Session Security Configuration
SESSION_COOKIE_AGE = 1800  # 30 minutes
SESSION_SAVE_EVERY_REQUEST = True
SESSION_EXPIRE_AT_BROWSER_CLOSE = False  # Changed: Allow sessions to persist for mobile apps during long syncs

# Django file upload limits - Balanced for security and large media files
# Note: Files larger than FILE_UPLOAD_MAX_MEMORY_SIZE automatically stream to disk
FILE_UPLOAD_MAX_MEMORY_SIZE = 104857600  # 100MB - files larger stream to disk (prevents memory DoS)
DATA_UPLOAD_MAX_MEMORY_SIZE = 26214400   # 25MB - POST data limit (prevents memory exhaustion)
DATA_UPLOAD_MAX_NUMBER_FIELDS = 10000    # Maximum number of form fields

# File upload settings
FILE_UPLOAD_PERMISSIONS = 0o644  # Default file permissions
FILE_UPLOAD_DIRECTORY_PERMISSIONS = 0o755  # Default directory permissions

# Session security - Note: These settings are overridden in development.py
SESSION_COOKIE_SECURE = True  # HTTPS only
SESSION_COOKIE_HTTPONLY = True  # No JavaScript access
SESSION_COOKIE_SAMESITE = 'Strict'  # CSRF protection
SESSION_COOKIE_NAME = 'exposcholar_sessionid'

# Admin session security
ADMIN_SESSION_TIMEOUT = 900  # 15 minutes for admin sessions
ADMIN_SESSION_WARNING = 300  # 5 minutes warning before timeout

# Input Sanitization Settings
INPUT_SANITIZATION_ENABLED = True
INPUT_SANITIZATION_STRICT_MODE = True
INPUT_SANITIZATION_LOG_SUSPICIOUS = True
INPUT_SANITIZATION_MAX_LENGTH = 10000  # Maximum input length
INPUT_SANITIZATION_ALLOW_HTML = False  # Allow HTML in input by default

# Email Configuration
EMAIL_BACKEND = 'django.core.mail.backends.console.EmailBackend'  # Development
EMAIL_HOST = os.environ.get('EMAIL_HOST', 'smtp.gmail.com')
EMAIL_PORT = int(os.environ.get('EMAIL_PORT', '587'))
EMAIL_USE_TLS = os.environ.get('EMAIL_USE_TLS', 'True').lower() == 'true'
EMAIL_HOST_USER = os.environ.get('EMAIL_HOST_USER', '')
EMAIL_HOST_PASSWORD = os.environ.get('EMAIL_HOST_PASSWORD', '')
DEFAULT_FROM_EMAIL = os.environ.get('DEFAULT_FROM_EMAIL', 'ExpoScholar <noreply@exposcholar.com>')
SERVER_EMAIL = os.environ.get('SERVER_EMAIL', 'server@exposcholar.com')

# Email Automation Settings
EMAIL_AUTOMATION_ENABLED = True
EMAIL_QUEUE_ENABLED = False  # Set to True when Celery is configured
EMAIL_RETRY_ATTEMPTS = 3
EMAIL_RETRY_DELAY = 60  # seconds
EMAIL_RATE_LIMIT = 100  # emails per hour
