#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Sanitized Forms module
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
Sanitized form fields and forms for ExpoScholar
Enhanced form security with automatic input sanitization
"""
from django import forms
from django.core.exceptions import ValidationError
from django.utils.translation import gettext_lazy as _
from .input_sanitization import InputSanitizer, validate_and_sanitize_input


class SanitizedCharField(forms.CharField):
    """
    CharField with automatic input sanitization
    """
    
    def __init__(self, *args, **kwargs):
        self.allow_html = kwargs.pop('allow_html', False)
        self.max_length = kwargs.pop('max_length', None)
        super().__init__(*args, **kwargs)
    
    def clean(self, value):
        value = super().clean(value)
        if value:
            try:
                return InputSanitizer.sanitize_text(
                    value, 
                    max_length=self.max_length, 
                    allow_html=self.allow_html
                )
            except ValidationError as e:
                raise ValidationError(_("Invalid input: %(error)s") % {'error': str(e)})
        return value


class SanitizedEmailField(forms.EmailField):
    """
    EmailField with automatic input sanitization
    """
    
    def clean(self, value):
        value = super().clean(value)
        if value:
            try:
                return InputSanitizer.sanitize_email(value)
            except ValidationError as e:
                raise ValidationError(_("Invalid email: %(error)s") % {'error': str(e)})
        return value


class SanitizedURLField(forms.URLField):
    """
    URLField with automatic input sanitization
    """
    
    def clean(self, value):
        value = super().clean(value)
        if value:
            try:
                return InputSanitizer.sanitize_url(value)
            except ValidationError as e:
                raise ValidationError(_("Invalid URL: %(error)s") % {'error': str(e)})
        return value


class SanitizedTextField(forms.CharField):
    """
    TextField with HTML sanitization
    """
    
    def __init__(self, *args, **kwargs):
        kwargs['widget'] = forms.Textarea
        super().__init__(*args, **kwargs)
    
    def clean(self, value):
        value = super().clean(value)
        if value:
            try:
                return InputSanitizer.sanitize_html(value)
            except ValidationError as e:
                raise ValidationError(_("Invalid HTML content: %(error)s") % {'error': str(e)})
        return value


class SanitizedDecimalField(forms.DecimalField):
    """
    DecimalField with validation for payment amounts
    """
    
    def __init__(self, *args, **kwargs):
        self.max_amount = kwargs.pop('max_amount', 1000000)  # $10,000 max
        super().__init__(*args, **kwargs)
    
    def clean(self, value):
        value = super().clean(value)
        if value is not None:
            if value < 0:
                raise ValidationError(_("Amount cannot be negative"))
            if value > self.max_amount:
                raise ValidationError(_("Amount exceeds maximum allowed"))
        return value


class SanitizedIntegerField(forms.IntegerField):
    """
    IntegerField with validation
    """
    
    def __init__(self, *args, **kwargs):
        self.min_value = kwargs.pop('min_value', None)
        self.max_value = kwargs.pop('max_value', None)
        super().__init__(*args, **kwargs)
    
    def clean(self, value):
        value = super().clean(value)
        if value is not None:
            if self.min_value is not None and value < self.min_value:
                raise ValidationError(_("Value must be at least %(min)s") % {'min': self.min_value})
            if self.max_value is not None and value > self.max_value:
                raise ValidationError(_("Value must be at most %(max)s") % {'max': self.max_value})
        return value


class SanitizedChoiceField(forms.ChoiceField):
    """
    ChoiceField with input validation
    """
    
    def clean(self, value):
        value = super().clean(value)
        if value:
            # Check for suspicious input
            if InputSanitizer.detect_suspicious_input(value):
                raise ValidationError(_("Invalid choice selected"))
        return value


class SanitizedMultipleChoiceField(forms.MultipleChoiceField):
    """
    MultipleChoiceField with input validation
    """
    
    def clean(self, value):
        value = super().clean(value)
        if value:
            # Check each choice for suspicious input
            for choice in value:
                if InputSanitizer.detect_suspicious_input(choice):
                    raise ValidationError(_("Invalid choice selected"))
        return value


class SanitizedFileField(forms.FileField):
    """
    FileField with file validation and sanitization
    """
    
    def __init__(self, *args, **kwargs):
        self.allowed_types = kwargs.pop('allowed_types', None)
        self.max_size = kwargs.pop('max_size', 10 * 1024 * 1024)  # 10MB default
        super().__init__(*args, **kwargs)
    
    def clean(self, value):
        value = super().clean(value)
        if value:
            try:
                filename, content_type, size = InputSanitizer.sanitize_file_upload(
                    value.name,
                    value.content_type,
                    value.size
                )
                
                # Check allowed types
                if self.allowed_types and content_type not in self.allowed_types:
                    raise ValidationError(_("File type not allowed"))
                
                # Check file size
                if size > self.max_size:
                    raise ValidationError(_("File too large"))
                
                # Update file attributes
                value.name = filename
                
            except ValidationError as e:
                raise ValidationError(_("Invalid file: %(error)s") % {'error': str(e)})
        return value


class SanitizedForm(forms.Form):
    """
    Base form class with automatic input sanitization
    """
    
    def clean(self):
        cleaned_data = super().clean()
        
        # Sanitize all string fields
        for field_name, value in cleaned_data.items():
            if isinstance(value, str) and value:
                try:
                    # Check for suspicious input
                    if InputSanitizer.detect_suspicious_input(value):
                        # Log suspicious input
                        InputSanitizer.log_suspicious_input(
                            value, 
                            f"Form field: {field_name}",
                            getattr(self, 'user_id', None)
                        )
                        raise ValidationError(_("Suspicious input detected"))
                    
                    # Sanitize the value
                    cleaned_data[field_name] = InputSanitizer.sanitize_text(value)
                    
                except ValidationError as e:
                    self.add_error(field_name, str(e))
        
        return cleaned_data


class SanitizedModelForm(forms.ModelForm):
    """
    ModelForm with automatic input sanitization
    """
    
    def clean(self):
        cleaned_data = super().clean()
        
        # Sanitize all string fields
        for field_name, value in cleaned_data.items():
            if isinstance(value, str) and value:
                try:
                    # Check for suspicious input
                    if InputSanitizer.detect_suspicious_input(value):
                        # Log suspicious input
                        InputSanitizer.log_suspicious_input(
                            value, 
                            f"ModelForm field: {field_name}",
                            getattr(self, 'user_id', None)
                        )
                        raise ValidationError(_("Suspicious input detected"))
                    
                    # Sanitize the value
                    cleaned_data[field_name] = InputSanitizer.sanitize_text(value)
                    
                except ValidationError as e:
                    self.add_error(field_name, str(e))
        
        return cleaned_data


# Payment-specific sanitized forms
class SanitizedPaymentForm(SanitizedForm):
    """
    Base form for payment-related forms with enhanced sanitization
    """
    
    def clean(self):
        cleaned_data = super().clean()
        
        # Additional payment-specific sanitization
        for field_name, value in cleaned_data.items():
            if isinstance(value, str) and value:
                try:
                    # Use payment-specific sanitization
                    if field_name.lower() in ['email', 'customer_email']:
                        cleaned_data[field_name] = InputSanitizer.sanitize_email(value)
                    elif field_name.lower() in ['url', 'return_url', 'cancel_url']:
                        cleaned_data[field_name] = InputSanitizer.sanitize_url(value)
                    elif field_name.lower() in ['description', 'notes']:
                        cleaned_data[field_name] = InputSanitizer.sanitize_text(value, max_length=500)
                    else:
                        cleaned_data[field_name] = InputSanitizer.sanitize_text(value, max_length=200)
                        
                except ValidationError as e:
                    self.add_error(field_name, str(e))
        
        return cleaned_data


class SanitizedAdminForm(SanitizedForm):
    """
    Base form for admin forms with enhanced sanitization
    """
    
    def clean(self):
        cleaned_data = super().clean()
        
        # Additional admin-specific sanitization
        for field_name, value in cleaned_data.items():
            if isinstance(value, str) and value:
                try:
                    # Use admin-specific sanitization
                    if field_name.lower() in ['email', 'user_email']:
                        cleaned_data[field_name] = InputSanitizer.sanitize_email(value)
                    elif field_name.lower() in ['url', 'redirect_url']:
                        cleaned_data[field_name] = InputSanitizer.sanitize_url(value)
                    elif field_name.lower() in ['description', 'notes', 'comments', 'reason']:
                        cleaned_data[field_name] = InputSanitizer.sanitize_text(value, max_length=1000, allow_html=True)
                    else:
                        cleaned_data[field_name] = InputSanitizer.sanitize_text(value, max_length=500)
                        
                except ValidationError as e:
                    self.add_error(field_name, str(e))
        
        return cleaned_data


# Utility functions for form sanitization
def sanitize_form_data(form_data: dict, form_type: str = 'general') -> dict:
    """
    Sanitize form data based on form type
    """
    try:
        if form_type == 'payment':
            return InputSanitizer.sanitize_payment_data(form_data)
        elif form_type == 'admin':
            return InputSanitizer.sanitize_admin_input(form_data)
        else:
            # General sanitization
            sanitized_data = {}
            for key, value in form_data.items():
                if isinstance(value, str):
                    sanitized_data[key] = InputSanitizer.sanitize_text(value)
                elif isinstance(value, dict):
                    sanitized_data[key] = sanitize_form_data(value, form_type)
                else:
                    sanitized_data[key] = value
            return sanitized_data
    except ValidationError as e:
        raise ValidationError(_("Form data sanitization failed: %(error)s") % {'error': str(e)})


def validate_form_field(field_value: any, field_type: str, **kwargs) -> any:
    """
    Validate and sanitize individual form field
    """
    try:
        return validate_and_sanitize_input(field_value, field_type, **kwargs)
    except ValidationError as e:
        raise ValidationError(_("Field validation failed: %(error)s") % {'error': str(e)})
