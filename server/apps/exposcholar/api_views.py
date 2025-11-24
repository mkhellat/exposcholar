#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# View handlers for exposcholar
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

from django.db import models  # pyright: ignore[reportMissingImports]
from django.shortcuts import get_object_or_404  # pyright: ignore[reportMissingImports]
from rest_framework import permissions, status  # pyright: ignore[reportMissingImports]
from rest_framework.response import Response  # pyright: ignore[reportMissingImports]
from rest_framework.views import APIView  # pyright: ignore[reportMissingImports]

from .models import Booth, BoothImage, BoothVideo, Country, Item, ItemImage
from .serializers import (BoothImageSerializer, BoothSerializer,
                          BoothVideoSerializer, ItemImageSerializer,
                          ItemSerializer)


class BoothCreateView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        # Enforce subscription quota
        if not request.user.can_create_booth():
            return Response(
                {
                    "detail": "booth_quota_exceeded",
                    "message": "You've reached your booth limit. Please upgrade your subscription.",
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        images_data = request.FILES.getlist("images", [])
        videos_data = request.FILES.getlist("videos", [])

        # Don't copy file objects - they can't be pickled
        booth_data = {key: value for key, value in request.data.items() if key not in ['images', 'videos']}
        serializer = BoothSerializer(data=booth_data)
        if serializer.is_valid():
            booth = serializer.save(user=request.user)

            # Handle multiple images
            for i, image_data in enumerate(images_data):
                BoothImage.objects.create(
                    booth=booth,
                    image=image_data,
                    order=i,
                    is_primary=(i == 0),  # First image is primary by default
                )

            # Handle videos
            for i, video_data in enumerate(videos_data):
                BoothVideo.objects.create(
                    booth=booth,
                    video=video_data,
                    order=i,
                    is_primary=(i == 0),  # First video is primary by default
                    title=request.data.get('title', ''),
                    description=request.data.get('description', ''),
                    file_size=video_data.size,
                )

            return Response(BoothSerializer(booth, context={'request': request}).data, status=status.HTTP_201_CREATED)
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)


class ItemCreateView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, booth_pk: int):
        booth = get_object_or_404(Booth, pk=booth_pk, user=request.user)

        # Enforce subscription quota
        if not request.user.can_create_item():
            return Response(
                {
                    "detail": "item_quota_exceeded",
                    "message": "You've reached your item limit. Please upgrade your subscription.",
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        # Handle images separately
        images_data = request.FILES.getlist("images", [])

        # Create item without images first
        item_data = request.data.copy()
        serializer = ItemSerializer(data=item_data)
        if serializer.is_valid():
            item = serializer.save(booth=booth)

            # Add images if provided
            for i, image_data in enumerate(images_data):
                ItemImage.objects.create(item=item, image=image_data, order=i)

            return Response(ItemSerializer(item).data, status=status.HTTP_201_CREATED)
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)


class BoothUpdateView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def put(self, request, booth_pk: int):
        booth = get_object_or_404(Booth, pk=booth_pk, user=request.user)

        images_data = request.FILES.getlist("images", [])
        videos_data = request.FILES.getlist("videos", [])

        # Don't copy file objects - they can't be pickled
        booth_data = {key: value for key, value in request.data.items() if key not in ['images', 'videos']}
        serializer = BoothSerializer(booth, data=booth_data, partial=True)
        if serializer.is_valid():
            serializer.save()

            # Handle new images
            if images_data:
                max_order = (
                    booth.images.aggregate(max_order=models.Max("order"))["max_order"]
                    or -1
                )
                for i, image_data in enumerate(images_data):
                    BoothImage.objects.create(
                        booth=booth, image=image_data, order=max_order + i + 1
                    )

            # Handle new videos
            if videos_data:
                max_order = (
                    booth.videos.aggregate(max_order=models.Max("order"))["max_order"]
                    or -1
                )
                for i, video_data in enumerate(videos_data):
                    BoothVideo.objects.create(
                        booth=booth, 
                        video=video_data, 
                        order=max_order + i + 1,
                        title=request.data.get('title', ''),
                        description=request.data.get('description', ''),
                        file_size=video_data.size,
                    )

            return Response(BoothSerializer(booth, context={'request': request}).data, status=status.HTTP_200_OK)
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)


class BoothListView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        booths = Booth.objects.filter(user=request.user).order_by("-created_at")
        serializer = BoothSerializer(booths, many=True, context={'request': request})
        return Response(serializer.data, status=status.HTTP_200_OK)


class ItemUpdateView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def put(self, request, booth_pk: int, item_pk: int):
        booth = get_object_or_404(Booth, pk=booth_pk, user=request.user)
        item = get_object_or_404(Item, pk=item_pk, booth=booth)

        # Check if item is being used in any orders
        if not item.can_be_edited():
            return Response(
                {
                    "error": "Item cannot be edited because it is being used in one or more orders",
                    "orders_count": item.orders_using_item.count(),
                    "orders": [
                        {
                            "id": order.id,
                            "status": order.status,
                            "customer": order.user.get_full_name() or order.user.username,
                            "created_at": order.created_at.isoformat(),
                        }
                        for order in item.orders_using_item
                    ]
                },
                status=status.HTTP_400_BAD_REQUEST
            )

        # Handle images separately
        images_data = request.FILES.getlist("images", [])

        # Update item data
        item_data = request.data.copy()
        serializer = ItemSerializer(item, data=item_data, partial=True)
        if serializer.is_valid():
            serializer.save()

            # Add new images if provided
            if images_data:
                # Get current max order
                max_order = (
                    item.images.aggregate(max_order=models.Max("order"))["max_order"]
                    or -1
                )

                for i, image_data in enumerate(images_data):
                    ItemImage.objects.create(
                        item=item, image=image_data, order=max_order + i + 1
                    )

            return Response(ItemSerializer(item).data, status=status.HTTP_200_OK)
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)


class ItemListView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request, booth_pk: int):
        booth = get_object_or_404(Booth, pk=booth_pk, user=request.user)
        items = Item.objects.filter(booth=booth).order_by("-created_at")
        serializer = ItemSerializer(items, many=True)
        return Response(serializer.data, status=status.HTTP_200_OK)


class ItemImageCreateView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, booth_pk: int, item_pk: int):
        booth = get_object_or_404(Booth, pk=booth_pk, user=request.user)
        item = get_object_or_404(Item, pk=item_pk, booth=booth)

        images_data = request.FILES.getlist("images", [])
        if not images_data:
            return Response(
                {"detail": "No images provided"}, status=status.HTTP_400_BAD_REQUEST
            )

        # Get current max order
        max_order = (
            item.images.aggregate(max_order=models.Max("order"))["max_order"] or -1
        )

        created_images = []
        for i, image_data in enumerate(images_data):
            item_image = ItemImage.objects.create(
                item=item, image=image_data, order=max_order + i + 1
            )
            created_images.append(ItemImageSerializer(item_image).data)

        return Response(created_images, status=status.HTTP_201_CREATED)


class ItemImageDeleteView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def delete(self, request, booth_pk: int, item_pk: int, image_pk: int):
        booth = get_object_or_404(Booth, pk=booth_pk, user=request.user)
        item = get_object_or_404(Item, pk=item_pk, booth=booth)
        image = get_object_or_404(ItemImage, pk=image_pk, item=item)

        image.delete()
        return Response(status=status.HTTP_204_NO_CONTENT)


class ItemImageSetPrimaryView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, booth_pk: int, item_pk: int, image_pk: int):
        booth = get_object_or_404(Booth, pk=booth_pk, user=request.user)
        item = get_object_or_404(Item, pk=item_pk, booth=booth)
        image = get_object_or_404(ItemImage, pk=image_pk, item=item)

        # Set this image as primary (the save method will handle unsetting others)
        image.is_primary = True
        image.save()

        return Response(ItemImageSerializer(image).data, status=status.HTTP_200_OK)


class BoothImageCreateView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, booth_pk: int):
        booth = get_object_or_404(Booth, pk=booth_pk, user=request.user)

        images_data = request.FILES.getlist("images", [])
        if not images_data:
            return Response(
                {"detail": "No images provided"}, status=status.HTTP_400_BAD_REQUEST
            )

        max_order = (
            booth.images.aggregate(max_order=models.Max("order"))["max_order"] or -1
        )

        created_images = []
        for i, image_data in enumerate(images_data):
            booth_image = BoothImage.objects.create(
                booth=booth, image=image_data, order=max_order + i + 1
            )
            created_images.append(BoothImageSerializer(booth_image).data)

        return Response(created_images, status=status.HTTP_201_CREATED)


class BoothImageDeleteView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def delete(self, request, booth_pk: int, image_pk: int):
        booth = get_object_or_404(Booth, pk=booth_pk, user=request.user)
        image = get_object_or_404(BoothImage, pk=image_pk, booth=booth)

        image.delete()
        return Response(status=status.HTTP_204_NO_CONTENT)


class BoothImageSetPrimaryView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, booth_pk: int, image_pk: int):
        booth = get_object_or_404(Booth, pk=booth_pk, user=request.user)
        image = get_object_or_404(BoothImage, pk=image_pk, booth=booth)

        # Set this image as primary (the save method will handle unsetting others)
        image.is_primary = True
        image.save()

        return Response(BoothImageSerializer(image).data, status=status.HTTP_200_OK)


class BoothVideoCreateView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, booth_pk: int):
        booth = get_object_or_404(Booth, pk=booth_pk, user=request.user)

        videos_data = request.FILES.getlist("videos", [])
        if not videos_data:
            return Response(
                {"detail": "No videos provided"}, status=status.HTTP_400_BAD_REQUEST
            )

        max_order = (
            booth.videos.aggregate(max_order=models.Max("order"))["max_order"] or -1
        )

        created_videos = []
        for i, video_data in enumerate(videos_data):
            booth_video = BoothVideo.objects.create(
                booth=booth, 
                video=video_data, 
                order=max_order + i + 1,
                title=request.data.get('title', ''),
                description=request.data.get('description', ''),
                file_size=video_data.size,
            )
            created_videos.append(BoothVideoSerializer(booth_video).data)

        return Response(created_videos, status=status.HTTP_201_CREATED)


class BoothVideoDeleteView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def delete(self, request, booth_pk: int, video_pk: int):
        booth = get_object_or_404(Booth, pk=booth_pk, user=request.user)
        video = get_object_or_404(BoothVideo, pk=video_pk, booth=booth)

        video.delete()
        return Response(status=status.HTTP_204_NO_CONTENT)


class BoothVideoSetPrimaryView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, booth_pk: int, video_pk: int):
        booth = get_object_or_404(Booth, pk=booth_pk, user=request.user)
        video = get_object_or_404(BoothVideo, pk=video_pk, booth=booth)

        # Set this video as primary (the save method will handle unsetting others)
        video.is_primary = True
        video.save()

        return Response(BoothVideoSerializer(video).data, status=status.HTTP_200_OK)


class CountryListView(APIView):
    """API view to list all countries for dropdown in mobile app"""
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        countries = Country.objects.all().order_by('name')
        data = [
            {
                "id": country.id,
                "name": country.name,
                "code": country.code if hasattr(country, 'code') else None
            }
            for country in countries
        ]
        return Response(data, status=status.HTTP_200_OK)


class HealthView(APIView):
    """Lightweight health check endpoint for mobile "Test Connection"."""
    permission_classes = [permissions.AllowAny]

    def get(self, request):
        return Response({"status": "ok"}, status=status.HTTP_200_OK)
