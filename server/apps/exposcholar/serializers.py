#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Serializers module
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

from rest_framework import serializers  # pyright: ignore[reportMissingImports]

from .models import Booth, BoothImage, BoothVideo, Item, ItemImage


class BoothImageSerializer(serializers.ModelSerializer):
    class Meta:
        model = BoothImage
        fields = ["id", "image", "order", "is_primary", "created_at"]
        read_only_fields = ["id", "created_at"]


class BoothVideoSerializer(serializers.ModelSerializer):
    file_size_mb = serializers.ReadOnlyField()
    duration_formatted = serializers.ReadOnlyField()
    video_url = serializers.SerializerMethodField()
    thumbnail_url = serializers.SerializerMethodField()

    class Meta:
        model = BoothVideo
        fields = [
            "id",
            "video",
            "video_url",
            "title",
            "description",
            "thumbnail",
            "thumbnail_url",
            "duration",
            "file_size",
            "file_size_mb",
            "duration_formatted",
            "order",
            "is_primary",
            "created_at",
        ]
        read_only_fields = ["id", "created_at", "file_size", "duration"]
    
    def get_video_url(self, obj):
        """Return the streaming URL for the video"""
        request = self.context.get('request')
        if request:
            return request.build_absolute_uri(f'/api/v1/videos/{obj.id}/stream/')
        return f'/api/v1/videos/{obj.id}/stream/'
    
    def get_thumbnail_url(self, obj):
        """Return the thumbnail URL if available"""
        if obj.thumbnail:
            request = self.context.get('request')
            if request:
                return request.build_absolute_uri(obj.thumbnail.url)
            return obj.thumbnail.url
        return None


class BoothSerializer(serializers.ModelSerializer):
    id = serializers.IntegerField(read_only=True)
    images = BoothImageSerializer(many=True, read_only=True)
    videos = BoothVideoSerializer(many=True, read_only=True)
    primary_image = serializers.SerializerMethodField()
    primary_video = serializers.SerializerMethodField()
    
    # Contact information fields from mobile app (write-only)
    contact_first_name = serializers.CharField(max_length=100, required=False, allow_blank=True, write_only=True)
    contact_last_name = serializers.CharField(max_length=100, required=False, allow_blank=True, write_only=True)
    contact_email = serializers.EmailField(required=False, allow_blank=True, write_only=True)
    contact_phone_number = serializers.CharField(max_length=50, required=False, allow_blank=True, write_only=True)
    contact_job_position = serializers.CharField(max_length=100, required=False, allow_blank=True, write_only=True)
    is_primary_contact = serializers.BooleanField(required=False, default=False, write_only=True)
    contact_additional_notes = serializers.CharField(required=False, allow_blank=True, write_only=True)

    class Meta:
        model = Booth
        fields = [
            "id",
            "title",
            "notes",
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
            "images",
            "videos",
            "primary_image",
            "primary_video",
            "created_at",
            "last_modified",
            # Contact fields
            "contact_first_name",
            "contact_last_name",
            "contact_email",
            "contact_phone_number",
            "contact_job_position",
            "is_primary_contact",
            "contact_additional_notes",
        ]
        read_only_fields = ["created_at", "last_modified"]
    
    def get_primary_image(self, obj):
        """Get the primary image for backward compatibility"""
        primary_img = obj.primary_image
        if primary_img:
            return BoothImageSerializer(primary_img).data
        return None

    def get_primary_video(self, obj):
        """Get the primary video"""
        primary_vid = obj.primary_video
        if primary_vid:
            return BoothVideoSerializer(primary_vid).data
        return None
    
    def create(self, validated_data):
        """Create booth and associated contact if contact info is provided"""
        # Extract contact data
        contact_data = {
            'first_name': validated_data.pop('contact_first_name', ''),
            'last_name': validated_data.pop('contact_last_name', ''),
            'email': validated_data.pop('contact_email', ''),
            'phone': validated_data.pop('contact_phone_number', ''),
            'position': validated_data.pop('contact_job_position', ''),
            'is_primary': validated_data.pop('is_primary_contact', False),
            'notes': validated_data.pop('contact_additional_notes', ''),
        }
        
        # Create booth
        booth = super().create(validated_data)
        
        # Create contact if at least first_name and email are provided
        if contact_data['first_name'] and contact_data['email']:
            from .models import Contact
            Contact.objects.create(booth=booth, **contact_data)
        
        return booth
    
    def update(self, instance, validated_data):
        """Update booth and create/update associated contact if contact info is provided"""
        # Extract contact data
        contact_data = {
            'first_name': validated_data.pop('contact_first_name', ''),
            'last_name': validated_data.pop('contact_last_name', ''),
            'email': validated_data.pop('contact_email', ''),
            'phone': validated_data.pop('contact_phone_number', ''),
            'position': validated_data.pop('contact_job_position', ''),
            'is_primary': validated_data.pop('is_primary_contact', False),
            'notes': validated_data.pop('contact_additional_notes', ''),
        }
        
        # Update booth
        booth = super().update(instance, validated_data)
        
        # Create or update contact if at least first_name and email are provided
        if contact_data['first_name'] and contact_data['email']:
            from .models import Contact
            
            # Try to find existing contact with same email for this booth
            contact = Contact.objects.filter(
                booth=booth,
                email=contact_data['email']
            ).first()
            
            if contact:
                # Update existing contact
                for key, value in contact_data.items():
                    setattr(contact, key, value)
                contact.save()
            else:
                # Create new contact
                Contact.objects.create(booth=booth, **contact_data)
        
        return booth

    def create(self, validated_data):
        """Create booth and associated contact if contact data is provided"""
        # Extract contact data
        contact_data = {
            'contact_first_name': validated_data.pop('contact_first_name', ''),
            'contact_last_name': validated_data.pop('contact_last_name', ''),
            'contact_email': validated_data.pop('contact_email', ''),
            'contact_phone_number': validated_data.pop('contact_phone_number', ''),
            'contact_job_position': validated_data.pop('contact_job_position', ''),
            'is_primary_contact': validated_data.pop('is_primary_contact', False),
            'contact_additional_notes': validated_data.pop('contact_additional_notes', ''),
        }
        
        # Create the booth
        booth = super().create(validated_data)
        
        # Create contact if contact data is provided
        self._create_contact_if_provided(booth, contact_data)
        
        return booth

    def update(self, instance, validated_data):
        """Update booth and handle contact data"""
        # Extract contact data
        contact_data = {
            'contact_first_name': validated_data.pop('contact_first_name', ''),
            'contact_last_name': validated_data.pop('contact_last_name', ''),
            'contact_email': validated_data.pop('contact_email', ''),
            'contact_phone_number': validated_data.pop('contact_phone_number', ''),
            'contact_job_position': validated_data.pop('contact_job_position', ''),
            'is_primary_contact': validated_data.pop('is_primary_contact', False),
            'contact_additional_notes': validated_data.pop('contact_additional_notes', ''),
        }
        
        # Update the booth
        booth = super().update(instance, validated_data)
        
        # Handle contact data
        self._create_or_update_contact(booth, contact_data)
        
        return booth

    def _create_contact_if_provided(self, booth, contact_data):
        """Create a contact if contact data is provided and valid"""
        # Only create contact if we have at least first name and email
        if (contact_data['contact_first_name'] and 
            contact_data['contact_last_name'] and 
            contact_data['contact_email']):
            
            from .models import Contact
            Contact.objects.create(
                booth=booth,
                first_name=contact_data['contact_first_name'],
                last_name=contact_data['contact_last_name'],
                email=contact_data['contact_email'],
                phone=contact_data['contact_phone_number'],
                position=contact_data['contact_job_position'],
                is_primary=contact_data['is_primary_contact'],
                notes=contact_data['contact_additional_notes'],
            )

    def _create_or_update_contact(self, booth, contact_data):
        """Create or update contact based on provided data"""
        # Only process if we have at least first name and email
        if (contact_data['contact_first_name'] and 
            contact_data['contact_last_name'] and 
            contact_data['contact_email']):
            
            from .models import Contact
            
            # Check if a contact already exists for this booth
            existing_contact = Contact.objects.filter(booth=booth).first()
            
            if existing_contact:
                # Update existing contact
                existing_contact.first_name = contact_data['contact_first_name']
                existing_contact.last_name = contact_data['contact_last_name']
                existing_contact.email = contact_data['contact_email']
                existing_contact.phone = contact_data['contact_phone_number']
                existing_contact.position = contact_data['contact_job_position']
                existing_contact.is_primary = contact_data['is_primary_contact']
                existing_contact.notes = contact_data['contact_additional_notes']
                existing_contact.save()
            else:
                # Create new contact
                Contact.objects.create(
                    booth=booth,
                    first_name=contact_data['contact_first_name'],
                    last_name=contact_data['contact_last_name'],
                    email=contact_data['contact_email'],
                    phone=contact_data['contact_phone_number'],
                    position=contact_data['contact_job_position'],
                    is_primary=contact_data['is_primary_contact'],
                    notes=contact_data['contact_additional_notes'],
                )


class ItemImageSerializer(serializers.ModelSerializer):
    class Meta:
        model = ItemImage
        fields = ["id", "image", "order", "is_primary", "created_at"]
        read_only_fields = ["id", "created_at"]


class ItemSerializer(serializers.ModelSerializer):
    id = serializers.IntegerField(read_only=True)
    images = ItemImageSerializer(many=True, read_only=True)
    primary_image = serializers.SerializerMethodField()

    class Meta:
        model = Item
        fields = [
            "id",
            "booth",
            "title",
            "description",
            "notes",
            "unit_price",
            "length",
            "width",
            "height",
            "volume",
            "package_volume",
            "pieces_per_box",
            "weight",
            "min_order_quantity",
            "images",
            "primary_image",
            "created_at",
            "last_modified",
        ]
        read_only_fields = ["created_at", "last_modified", "booth"]

    def get_primary_image(self, obj):
        """Get the first image for backward compatibility"""
        primary_img = obj.primary_image
        if primary_img:
            return ItemImageSerializer(primary_img).data
        return None
