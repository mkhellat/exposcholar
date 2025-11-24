#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Form definitions for exposcholar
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

from decimal import Decimal, InvalidOperation

from django import forms  # pyright: ignore[reportMissingImports]
from django.forms import inlineformset_factory  # pyright: ignore[reportMissingImports]
from django.utils.translation import gettext_lazy as _  # pyright: ignore[reportMissingImports]
from django.utils.safestring import mark_safe  # pyright: ignore[reportMissingImports]
from django.forms.utils import flatatt  # pyright: ignore[reportMissingImports]

from .models import (Booth, BoothImage, Category, Contact, ContainerType,
                     Country, Item, ItemImage, Order, OrderItem)
from .countries_list import COUNTRIES


class CountrySelectWidget(forms.Select):
    """Custom widget that adds flag data attributes to country options."""
    
    def render_option(self, selected_choices, option_value, option_label):
        if option_value is None:
            option_value = ''
        option_value = str(option_value)
        if option_value in selected_choices:
            selected_html = mark_safe(' selected="selected"')
            if not self.allow_multiple_selected:
                # Only allow for a single selection.
                selected_choices.remove(option_value)
        else:
            selected_html = ''
        
        # Get flag emoji from the country object
        flag_emoji = '🌍'  # Default fallback
        try:
            if option_value:
                country = Country.objects.get(pk=option_value)
                flag_emoji = country.flag_emoji or '🌍'
        except Country.DoesNotExist:
            pass
        
        return mark_safe(f'<option value="{option_value}" data-flag="{flag_emoji}"{selected_html}>{option_label}</option>')
    
    def render(self, name, value, attrs=None, renderer=None):
        """Override render to ensure all options use our custom render_option method."""
        if attrs is None:
            attrs = {}
        
        # Start with widget's own attrs, then merge with provided attrs
        final_attrs = self.attrs.copy()
        final_attrs.update(attrs)
        final_attrs['name'] = name
        
        # Get the choices from the field
        choices = self.choices
        
        # Build the options HTML
        options = []
        for option_value, option_label in choices:
            if option_value is None:
                option_value = ''
            option_value = str(option_value)
            
            # Use our custom render_option method
            option_html = self.render_option([str(value)] if value else [], option_value, option_label)
            options.append(option_html)
        
        # Build the complete select element with proper attributes
        attrs_str = flatatt(final_attrs)
        output = [f'<select{attrs_str}>']
        output.extend(options)
        output.append('</select>')
        
        return mark_safe('\n'.join(output))
    
    def format_value(self, value):
        """Override format_value to ensure proper value handling."""
        if value is None:
            return ''
        return str(value)


class BootstrapModelForm(forms.ModelForm):
    """
    Base form class that adds Bootstrap classes to form fields
    """

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)

        def append_class(widget, class_name: str):
            existing = widget.attrs.get("class", "").strip()
            classes = existing.split() if existing else []
            if class_name not in classes:
                classes.append(class_name)
            widget.attrs["class"] = " ".join(classes).strip()

        for field in self.fields.values():
            widget = field.widget
            if isinstance(
                widget, (forms.TextInput, forms.NumberInput, forms.EmailInput, forms.URLInput)
            ):
                append_class(widget, "form-control")
            elif isinstance(widget, forms.Textarea):
                append_class(widget, "form-control")
            elif isinstance(widget, forms.SelectMultiple):
                append_class(widget, "form-select")
            elif isinstance(widget, forms.Select):
                append_class(widget, "form-select")
            elif isinstance(widget, forms.CheckboxInput):
                append_class(widget, "form-check-input")
            elif isinstance(widget, forms.FileInput):
                append_class(widget, "form-control")


class BoothForm(BootstrapModelForm):
    """
    Form for creating and updating Booth instances
    """
    
    # Override country field to use static dropdown list
    country = forms.ChoiceField(
        choices=[('', '--- Select Country ---')] + [(c, c) for c in COUNTRIES],
        required=False,
        label=_("Country"),
        widget=forms.Select(),
    )

    class Meta:
        model = Booth
        fields = [
            "title",
            "address",
            "city",
            "state",
            "postal_code",
            "country",
            "booth_number",
            "hall",
            "event_name",
            "event_date",
            "website",
            "phone",
            "notes",
        ]
        labels = {
            "title": _("Booth Title (Optional)"),
            "address": _("Address"),
            "city": _("City"),
            "state": _("State/Province"),
            "postal_code": _("Postal/ZIP Code"),
            "country": _("Country"),
            "booth_number": _("Booth Number (Optional)"),
            "hall": _("Hall (Optional)"),
            "event_name": _("Event Name (Optional)"),
            "event_date": _("Event Date (Optional)"),
            "website": _("Company Website"),
            "phone": _("Company Phone"),
            "notes": _("Additional Notes (Optional)"),
        }
        widgets = {
            "notes": forms.Textarea(
                attrs={
                    "rows": 3,
                    "placeholder": _("Any additional notes about this booth..."),
                },
            ),
            "address": forms.Textarea(
                attrs={
                    "rows": 3,
                    "placeholder": _("Enter the complete address..."),
                },
            ),
            "website": forms.URLInput(
                attrs={
                    "placeholder": _("https://example.com"),
                    "type": "url",
                    "class": "form-control",
                },
            ),
            "phone": forms.TextInput(
                attrs={
                    "placeholder": _("+1 234 567 8900"),
                    "type": "tel",
                    "class": "form-control",
                },
            ),
        }


class TaggingMultipleChoiceField(forms.MultipleChoiceField):
    """Multiple choice field that permits values not present in choices.

    Useful with Select2 tagging where free-typed entries are allowed.
    """

    def validate(self, value):
        # Skip default choice membership validation; only enforce required semantics
        if self.required and not value:
            raise forms.ValidationError(
                self.error_messages["required"], code="required"
            )


class ContactForm(BootstrapModelForm):
    """
    Form for creating and updating Contact instances
    """

    class Meta:
        model = Contact
        fields = [
            "first_name",
            "last_name",
            "email",
            "phone",
            "position",
            "is_primary",
            "notes",
        ]
        labels = {
            "first_name": _("First Name"),
            "last_name": _("Last Name"),
            "email": _("Email Address"),
            "phone": _("Phone Number (Optional)"),
            "position": _("Job Position (Optional)"),
            "is_primary": _("Primary Contact"),
            "notes": _("Additional Notes (Optional)"),
        }
        widgets = {
            "notes": forms.Textarea(
                attrs={
                    "rows": 3,
                    "placeholder": _("Any additional notes about this contact..."),
                },
            ),
        }


class CategoryForm(BootstrapModelForm):
    """
    Form for creating and updating Category instances
    """

    class Meta:
        model = Category
        fields = ["name", "description"]
        labels = {
            "name": _("Category Name"),
            "description": _("Description (Optional)"),
        }
        widgets = {
            "description": forms.Textarea(
                attrs={
                    "rows": 3,
                    "placeholder": _("Describe this category..."),
                },
            ),
        }


class ItemForm(BootstrapModelForm):
    """
    Form for creating and updating Item instances
    """

    # Searchable multi-select with tagging support (new entries allowed)
    categories = TaggingMultipleChoiceField(
        required=False,
        widget=forms.SelectMultiple(
            attrs={
                "class": "form-select select2-tags",
                "data-placeholder": "Search, select, or type to add categories",
            }
        ),
        label=_("Categories (Optional)"),
        help_text=_("Search existing categories or type to add new ones."),
    )

    class Meta:
        model = Item
        fields = [
            "title",
            "description",
            "notes",
            "unit_price",
            "min_order_quantity",
            "length",
            "width",
            "height",
            "weight",
            "package_volume",
            "pieces_per_box",
            "availability_status",
            "lead_time_days",
        ]
        labels = {
            "title": _("Item Title (Optional)"),
            "description": _("Description (Optional)"),
            "notes": _("Additional Notes (Optional)"),
            "unit_price": _("Unit Price (Optional)"),
            "min_order_quantity": _("Minimum Order Quantity"),
            "length": _("Length (cm) (Optional)"),
            "width": _("Width (cm) (Optional)"),
            "height": _("Height (cm) (Optional)"),
            "weight": _("Weight (kg) (Optional)"),
            "package_volume": _("CBM (M³)"),
            "pieces_per_box": _("Pieces per Box"),
            "availability_status": _("Availability Status"),
            "lead_time_days": _("Lead Time (Days)"),
        }
        widgets = {
            "description": forms.Textarea(
                attrs={
                    "rows": 3,
                    "placeholder": _("Describe this item..."),
                },
            ),
            "notes": forms.Textarea(
                attrs={
                    "rows": 3,
                    "placeholder": _("Any additional notes about this item..."),
                },
            ),
            "pieces_per_box": forms.NumberInput(
                attrs={
                    "placeholder": _("Number of pieces per box (must be ≥ 1)"),
                    "min": 1,
                    "step": 1,
                    "type": "number",
                }
            ),
            "package_volume": forms.NumberInput(
                attrs={
                    "placeholder": _("Enter a positive CBM value"),
                    "min": 0.0001,  # Minimum positive value
                    "step": 0.0001,  # Allow decimal steps
                    "type": "number",
                }
            ),
            "availability_status": forms.Select(
                attrs={
                    "class": "form-select",
                }
            ),
            "lead_time_days": forms.NumberInput(
                attrs={
                    "placeholder": _("Enter lead time in days (e.g., 63)"),
                    "min": 1,
                    "step": 1,
                    "type": "number",
                    "class": "form-control",
                }
            ),
        }

    def __init__(self, *args, user=None, **kwargs):
        super().__init__(*args, **kwargs)
        self.user = user
        # Only include choices for currently selected categories so the raw HTML
        # doesn't render the full list. Select2 will load others via AJAX.
        selected_ids = []
        if self.instance.pk:
            selected_ids = list(self.instance.categories.values_list("id", flat=True))
            self.initial["categories"] = [str(cid) for cid in selected_ids]

        if selected_ids:
            selected_categories = Category.objects.filter(id__in=selected_ids)
            self.fields["categories"].choices = [
                (str(cat.id), cat.name) for cat in selected_categories
            ]
        else:
            self.fields["categories"].choices = []

        # Make pieces_per_box required in the form
        self.fields["pieces_per_box"].required = False
        self.fields["pieces_per_box"].min_value = 1

    def clean_categories(self):
        """Accept selected category IDs and free-typed names; create as needed."""
        if not self.user:
            return []

        values = self.cleaned_data.get("categories", []) or []
        selected_categories = []

        # Build a lookup of the user's existing categories by id and by lowercased name
        existing_by_id = {
            str(cat.id): cat for cat in Category.objects.filter(user=self.user)
        }
        existing_by_name = {
            cat.name.strip().lower(): cat
            for cat in Category.objects.filter(user=self.user)
        }

        for value in values:
            value_str = str(value).strip()
            # If the value matches an existing id, use it
            if value_str in existing_by_id:
                selected_categories.append(existing_by_id[value_str])
                continue

            # Otherwise treat as a new or existing name (case-insensitive)
            name_key = value_str.lower()
            if name_key in existing_by_name:
                selected_categories.append(existing_by_name[name_key])
            else:
                category, _ = Category.objects.get_or_create(
                    user=self.user, name=value_str, defaults={"description": None}
                )
                selected_categories.append(category)

        return selected_categories

    def clean_package_volume(self):
        value = self.cleaned_data.get("package_volume")
        if value is None:
            # If the field is optional, this is fine.
            # If it's required, Django's default validation will catch it.
            return value

        try:
            value = Decimal(value)
        except (
            ValueError,
            InvalidOperation,
        ):  # InvalidOperation for Decimal conversion errors
            raise forms.ValidationError(_("Invalid CBM value."))

        if value <= 0:
            raise forms.ValidationError(_("Invalid CBM value."))
        return value

    def clean_pieces_per_box(self):
        value = self.cleaned_data.get("pieces_per_box")
        # If the field is optional and empty, return None or an empty string.
        # The `required=False` in __init__ handles making it optional.
        if value is None:
            return value

        if value < 1:
            raise forms.ValidationError(
                _("Please enter a value greater than or equal to 1.")
            )
        return value

    def save(self, commit=True):
        instance = super().save(commit=False)

        if commit:
            instance.save()
            # Always set categories, allowing clearing
            categories = self.cleaned_data.get("categories", [])
            instance.categories.set(categories)

        return instance


class MultipleFileInput(forms.ClearableFileInput):
    allow_multiple_selected = True

    def __init__(self, *args, **kwargs):
        kwargs.setdefault("attrs", {}).update({"multiple": True})
        super().__init__(*args, **kwargs)

    def value_from_datadict(self, data, files, name):
        if hasattr(files, "getlist"):
            return files.getlist(name)
        return files.get(name)


class ItemImageForm(forms.ModelForm):
    """
    Form for handling multiple images for an item
    """

    images = forms.FileField(
        widget=MultipleFileInput(),
        required=False,
        label=_("Item Images"),
        help_text=_("Select multiple images for this item"),
    )

    class Meta:
        model = ItemImage
        fields = ["image"]

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.fields["image"].required = False

    def clean_images(self):
        from .constants import MAX_IMAGE_SIZE_BYTES
        
        images = self.files.getlist("images")
        if not images:
            return []

        # Validate each image with reasonable size limit
        for image in images:
            if MAX_IMAGE_SIZE_BYTES and image.size > MAX_IMAGE_SIZE_BYTES:
                raise forms.ValidationError(_("Image size cannot exceed {}MB").format(MAX_IMAGE_SIZE_BYTES // (1024 * 1024)))

            # Check file type
            if not image.content_type.startswith("image/"):
                raise forms.ValidationError(_("Only image files are allowed"))

        return images


class BoothImageForm(forms.ModelForm):
    """
    Form for handling multiple images for a booth
    """

    images = forms.FileField(
        widget=MultipleFileInput(),
        required=False,
        label=_("Booth Images"),
        help_text=_("Select multiple images for this booth"),
    )

    class Meta:
        model = BoothImage
        fields = ["image"]

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.fields["image"].required = False

    def clean_images(self):
        from .constants import MAX_IMAGE_SIZE_BYTES
        
        images = self.files.getlist("images")
        if not images:
            return []

        # Validate each image with reasonable size limit
        for image in images:
            if MAX_IMAGE_SIZE_BYTES and image.size > MAX_IMAGE_SIZE_BYTES:
                raise forms.ValidationError(_("Image size cannot exceed {}MB").format(MAX_IMAGE_SIZE_BYTES // (1024 * 1024)))

            # Check file type
            if not image.content_type.startswith("image/"):
                raise forms.ValidationError(_("Only image files are allowed"))

        return images


class OrderForm(BootstrapModelForm):
    # Event name field (mandatory)
    event_name = forms.ChoiceField(
        label=_("Event Name"),
        widget=forms.Select(
            attrs={
                "class": "form-select select2-event",  # Add class for Select2
                "data-placeholder": _("Select an event"),
            }
        ),
        required=True,
    )
    # Origin country field (optional)
    origin_country = forms.ModelChoiceField(
        queryset=Country.objects.none(),  # Will be set in __init__
        label=_("Country of Origin (Optional)"),
        widget=CountrySelectWidget(
            attrs={
                "class": "form-select country-dropdown",
                "data-placeholder": _("Select a country"),
            }
        ),
        required=False,
        empty_label=_("Select a country"),
    )
    
    # Container input method selection
    container_input_method = forms.ChoiceField(
        choices=[
            ('dropdown', _('Select from predefined containers')),
            ('manual', _('Enter container details manually')),
        ],
        label=_("Container Input Method"),
        widget=forms.RadioSelect(
            attrs={
                "class": "form-check-input",
                "id": "container-input-method",
            }
        ),
        initial='dropdown',
        required=True,
    )
    
    # Manual container fields
    manual_container_name = forms.CharField(
        max_length=100,
        required=False,
        label=_("Container Name"),
        widget=forms.TextInput(
            attrs={
                "placeholder": _("e.g., Custom 30ft Container"),
                "class": "form-control",
            }
        ),
    )
    manual_container_volume = forms.DecimalField(
        max_digits=10,
        decimal_places=2,
        required=False,
        label=_("Container Volume (m³)"),
        widget=forms.NumberInput(
            attrs={
                "placeholder": _("Enter volume in cubic meters"),
                "min": 0.01,
                "step": 0.01,
                "class": "form-control",
            }
        ),
    )
    manual_container_description = forms.CharField(
        required=False,
        label=_("Container Description"),
        widget=forms.Textarea(
            attrs={
                "rows": 2,
                "placeholder": _("Optional description of the container"),
                "class": "form-control",
            }
        ),
    )
    
    shipping_cost = forms.DecimalField(
        max_digits=10,
        decimal_places=2,
        required=False,  # Optional, as it might be calculated later
        label=_("Shipping Cost"),
        widget=forms.NumberInput(
            attrs={
                "placeholder": _("Enter shipping cost"),
                "min": 0.00,
                "step": 0.01,
            }
        ),
    )
    order_notes = forms.CharField(
        widget=forms.Textarea(
            attrs={
                "rows": 3,
                "placeholder": _("Any additional notes for this order..."),
            }
        ),
        label=_("Order Notes (Optional)"),
        required=False,
    )

    class Meta:
        model = Order
        fields = [
            "event_name",
            "origin_country",
            "shipping_container",
            "shipping_cost",
            "order_notes",
        ]
        widgets = {
            "shipping_container": forms.Select(
                attrs={
                    "class": "form-select",
                    "data-placeholder": _("Select a container type"),
                }
            ),
        }

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        # Set queryset for shipping_container explicitly
        self.fields[
            "shipping_container"
        ].queryset = ContainerType.objects.all().order_by("volume")
        self.fields["shipping_container"].empty_label = _("Select a container type")
        
        # Get unique event names from all booths
        from .models import Booth
        event_names = Booth.objects.exclude(event_name='').exclude(event_name__isnull=True).values_list('event_name', flat=True).distinct().order_by('event_name')
        
        # Create choices for the event_name field
        event_choices = [('', _('Select an event'))] + [(event, event) for event in event_names]
        self.fields['event_name'].choices = event_choices
        
        # Get all countries (system + user-created) ordered by name
        # Note: Countries should be populated via management command or migrations, not in forms
        all_countries = Country.objects.filter(is_active=True).order_by('name')
        
        # Show all countries in the dropdown
        self.fields['origin_country'].queryset = all_countries

    def clean_shipping_cost(self):
        value = self.cleaned_data.get("shipping_cost")
        if value is not None and value < 0:
            raise forms.ValidationError(_("Shipping cost cannot be negative."))
        return value

    def clean_manual_container_volume(self):
        volume = self.cleaned_data.get("manual_container_volume")
        if volume is not None and volume <= 0:
            raise forms.ValidationError(_("Container volume must be greater than 0."))
        return volume

    def clean(self):
        cleaned_data = super().clean()
        container_input_method = cleaned_data.get("container_input_method")
        
        if container_input_method == "manual":
            # Validate manual container fields
            manual_name = cleaned_data.get("manual_container_name")
            manual_volume = cleaned_data.get("manual_container_volume")
            
            if not manual_name:
                self.add_error("manual_container_name", _("Container name is required when entering manually."))
            
            if not manual_volume:
                self.add_error("manual_container_volume", _("Container volume is required when entering manually."))
            elif manual_volume <= 0:
                self.add_error("manual_container_volume", _("Container volume must be greater than 0."))
        
        elif container_input_method == "dropdown":
            # Validate dropdown selection
            shipping_container = cleaned_data.get("shipping_container")
            if not shipping_container:
                self.add_error("shipping_container", _("Please select a container type."))
        
        return cleaned_data


class OrderItemForm(BootstrapModelForm):
    # Explicitly define quantity field to ensure it's always editable
    quantity = forms.IntegerField(
        widget=forms.NumberInput(
            attrs={
                "class": "form-control",
                "step": 1,
                "placeholder": _("Enter package quantity"),
                "id": "id_quantity"
            }
        ),
        label=_("Package Quantity"),
        help_text=_("Enter the number of packages/boxes you want to order")
    )
    
    class Meta:
        model = OrderItem
        fields = ["item", "quantity"]
        widgets = {
            "item": forms.Select(
                attrs={"class": "form-select", "data-placeholder": _("Select an item")}
            ),
        }

    def __init__(self, *args, user=None, **kwargs):
        super().__init__(*args, **kwargs)
        
        # Ensure quantity field is always editable and provide range info
        if 'quantity' in self.fields:
            # Get the selected item to determine quantity range
            item = None
            if self.instance and self.instance.pk and self.instance.item:
                item = self.instance.item
            elif 'item' in self.initial:
                try:
                    item = Item.objects.get(pk=self.initial['item'])
                except Item.DoesNotExist:
                    pass
            
            # Set quantity field attributes
            self.fields['quantity'].widget.attrs.update({
                'class': 'form-control',
                'min': 1,
                'step': 1,
                'placeholder': _('Enter quantity'),
                'id': 'id_quantity'
            })
            
            # Remove any attributes that might make field non-editable
            self.fields['quantity'].disabled = False
            self.fields['quantity'].widget.attrs.pop('readonly', None)
            self.fields['quantity'].widget.attrs.pop('disabled', None)
            
            # Set minimum value based on item's minimum package quantity (for HTML5 validation only)
            if item and item.min_order_quantity:
                min_package_quantity = item.get_min_package_quantity()
                self.fields['quantity'].widget.attrs['min'] = min_package_quantity
                self.fields['quantity'].help_text = _(
                    f"Enter the number of packages you want to order. "
                    f"Minimum package quantity for this item is {min_package_quantity} packages."
                )
            else:
                self.fields['quantity'].help_text = _(
                    "Enter the number of packages you want to order."
                )
        
        # If this is an existing OrderItem being edited, ensure its item is in the queryset
        if self.instance and self.instance.pk:
            # For existing items, allow any item to be selected (or validated)
            # This is crucial for formsets editing existing data
            self.fields["item"].queryset = Item.objects.all()
        elif user:
            # For new items, filter by booths belonging to the current user
            self.fields["item"].queryset = Item.objects.filter(booth__user=user)
        else:
            # Fallback for cases without a user or instance (shouldn't happen in typical flow)
            self.fields["item"].queryset = Item.objects.none()  # Or raise an error

    def clean_quantity(self):
        """
        Validate package quantity.
        Quantity field represents NUMBER OF PACKAGES/BOXES, not individual items.
        """
        package_quantity = self.cleaned_data.get("quantity")
        item = self.cleaned_data.get("item")

        if not item or not package_quantity:
            return package_quantity

        # Calculate minimum package quantity: MOQ ÷ Items Per Box (rounded up)
        items_per_box = item.pieces_per_box if item.pieces_per_box and item.pieces_per_box > 0 else 1
        min_package_quantity = (item.min_order_quantity + items_per_box - 1) // items_per_box  # Ceiling division
        
        # Calculate total items in the entered package quantity
        total_items = package_quantity * items_per_box
        
        if package_quantity < min_package_quantity:
            raise forms.ValidationError(
                f"Minimum package quantity is {min_package_quantity} packages. "
                f"Each package contains {items_per_box} items. "
                f"MOQ is {item.min_order_quantity} items = {min_package_quantity} packages minimum."
            )

        return package_quantity


# Formset for editing multiple OrderItem instances
OrderItemFormSet = inlineformset_factory(
    Order,  # Parent model
    OrderItem,  # Child model
    form=OrderItemForm,  # Form to use for each item
    fields=["item", "quantity"],  # Fields to include in the form
    extra=0,  # No extra empty forms by default
    can_delete=True,  # Allow deleting existing items
    widgets={
        "item": forms.Select(
            attrs={"class": "form-select", "data-placeholder": _("Select an item")}
        ),
        "quantity": forms.NumberInput(
            attrs={
                "class": "form-control", 
                "min": 1,
                "step": 1,
                "placeholder": _("Enter quantity")
            }
        ),
    },
)


class ShippingCalculatorForm(forms.Form):
    event_name = forms.ChoiceField(
        label=_("Event Name"),
        required=True,
    )
    origin_country = forms.ModelChoiceField(
        queryset=Country.objects.all().order_by('name'),
        label=_("Origin Country (Optional)"),
        widget=CountrySelectWidget(),
        required=False,
        empty_label=_("Select a country"),
    )
    destination_country = forms.ModelChoiceField(
        queryset=Country.objects.all(),
        label="Destination Country",
    )
    container_type = forms.ModelChoiceField(
        queryset=ContainerType.objects.all(),
        label="Container Type",
        required=False,
    )

    def __init__(self, *args, **kwargs):
        request = kwargs.pop('request', None)
        super().__init__(*args, **kwargs)
        self.fields["container_type"].queryset = ContainerType.objects.all().order_by(
            "volume"
        )
        
        # Get unique event names from all booths
        from .models import Booth
        event_names = Booth.objects.exclude(event_name='').exclude(event_name__isnull=True).values_list('event_name', flat=True).distinct().order_by('event_name')
        
        # Create choices for the event_name field
        event_choices = [('', _('Select an event'))] + [(event, event) for event in event_names]
        self.fields['event_name'].choices = event_choices
        
        # Update country queryset to show user's countries + system countries
        # Note: Countries should be populated via management command or migrations, not in forms
        if request and request.user.is_authenticated:
            user_countries = Country.objects.filter(created_by=request.user).order_by('name')
            system_countries = Country.objects.filter(is_system_country=True, is_active=True).order_by('name')
            all_countries = (user_countries | system_countries).distinct().order_by('name')
        else:
            # Fallback to system countries only if no authenticated user
            all_countries = Country.objects.filter(is_system_country=True, is_active=True).order_by('name')
        
        self.fields['origin_country'].queryset = all_countries

        # Add Bootstrap classes and flag data attributes
        for field in self.fields.values():
            if isinstance(field.widget, forms.Select):
                field.widget.attrs.update({"class": "form-select"})
            else:
                field.widget.attrs.update({"class": "form-control"})
        
        # Add flag data attributes to country options
        if hasattr(self.fields['origin_country'].widget, 'choices'):
            # This will be handled in the template with custom widget rendering
            pass


class CountryForm(BootstrapModelForm):
    """Form for creating and editing user countries."""
    
    class Meta:
        model = Country
        fields = ['name', 'code', 'flag_emoji', 'region', 'notes']
        widgets = {
            'name': forms.TextInput(attrs={
                'class': 'form-control',
                'placeholder': 'Enter country name (e.g., United States)'
            }),
            'code': forms.TextInput(attrs={
                'class': 'form-control',
                'placeholder': 'Enter 2-letter code (e.g., US)',
                'maxlength': 2,
                'style': 'text-transform: uppercase;'
            }),
            'flag_emoji': forms.TextInput(attrs={
                'class': 'form-control',
                'placeholder': 'Enter flag emoji (e.g., 🇺🇸)',
                'maxlength': 10
            }),
            'region': forms.TextInput(attrs={
                'class': 'form-control',
                'placeholder': 'Enter region (e.g., North America)'
            }),
            'notes': forms.Textarea(attrs={
                'class': 'form-control',
                'rows': 3,
                'placeholder': 'Optional notes about this country'
            })
        }
    
    def __init__(self, *args, **kwargs):
        self.user = kwargs.pop('user', None)
        super().__init__(*args, **kwargs)
        
        # Add help text
        self.fields['name'].help_text = "Full country name"
        self.fields['code'].help_text = "ISO 2-letter country code"
        self.fields['flag_emoji'].help_text = "Unicode flag emoji (optional)"
        self.fields['region'].help_text = "Geographic region (optional)"
        self.fields['notes'].help_text = "Personal notes (optional)"
    
    def clean_code(self):
        code = self.cleaned_data.get('code', '').upper()
        if len(code) != 2:
            raise forms.ValidationError("Country code must be exactly 2 letters.")
        return code
    
    def clean_name(self):
        name = self.cleaned_data.get('name', '').strip()
        if not name:
            raise forms.ValidationError("Country name is required.")
        
        # Check for duplicates within user's countries
        if self.user and not self.instance.pk:
            if Country.objects.filter(name=name, created_by=self.user).exists():
                raise forms.ValidationError("You already have a country with this name.")
        
        return name
    
    def save(self, commit=True):
        country = super().save(commit=False)
        if self.user:
            country.created_by = self.user
            country.is_system_country = False
        if commit:
            country.save()
        return country
