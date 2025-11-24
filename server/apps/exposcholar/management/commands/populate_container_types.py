#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Populate Container Types Django management command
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
Management command to populate container types for shipping calculations
"""
from django.core.management.base import BaseCommand
from apps.exposcholar.models import ContainerType


class Command(BaseCommand):
    help = 'Populate container types for shipping calculations'

    def add_arguments(self, parser):
        parser.add_argument(
            '--reset',
            action='store_true',
            help='Reset all container types (removes existing containers)',
        )

    def handle(self, *args, **options):
        if options['reset']:
            self.stdout.write("Resetting container types...")
            ContainerType.objects.all().delete()
            self.stdout.write(self.style.WARNING("Existing container types removed."))

        # Standard shipping container types with their volumes in cubic meters
        container_types = [
            {
                'name': '20ft Standard Container',
                'description': 'Standard 20-foot shipping container',
                'volume': 33.2
            },
            {
                'name': '40ft Standard Container',
                'description': 'Standard 40-foot shipping container',
                'volume': 67.7
            },
            {
                'name': '40ft High Cube Container',
                'description': '40-foot high cube container with extra height',
                'volume': 76.4
            },
            {
                'name': '45ft High Cube Container',
                'description': '45-foot high cube container',
                'volume': 86.1
            },
            {
                'name': '20ft Refrigerated Container',
                'description': '20-foot refrigerated container (reefer)',
                'volume': 28.3
            },
            {
                'name': '40ft Refrigerated Container',
                'description': '40-foot refrigerated container (reefer)',
                'volume': 59.3
            },
            {
                'name': '20ft Open Top Container',
                'description': '20-foot open top container for oversized cargo',
                'volume': 33.2
            },
            {
                'name': '40ft Open Top Container',
                'description': '40-foot open top container for oversized cargo',
                'volume': 67.7
            },
            {
                'name': '20ft Flat Rack Container',
                'description': '20-foot flat rack container for heavy machinery',
                'volume': 33.2
            },
            {
                'name': '40ft Flat Rack Container',
                'description': '40-foot flat rack container for heavy machinery',
                'volume': 67.7
            },
            {
                'name': 'Small Package (0.1m³)',
                'description': 'Small package for lightweight items',
                'volume': 0.1
            },
            {
                'name': 'Medium Package (0.5m³)',
                'description': 'Medium package for regular items',
                'volume': 0.5
            },
            {
                'name': 'Large Package (1.0m³)',
                'description': 'Large package for bulky items',
                'volume': 1.0
            },
            {
                'name': 'Extra Large Package (2.0m³)',
                'description': 'Extra large package for very bulky items',
                'volume': 2.0
            },
            {
                'name': 'Custom Container',
                'description': 'Custom container size (volume to be specified manually)',
                'volume': 0.0  # Will be overridden by manual input
            }
        ]

        created_count = 0
        updated_count = 0

        for container_data in container_types:
            container, created = ContainerType.objects.get_or_create(
                name=container_data['name'],
                defaults={
                    'description': container_data['description'],
                    'volume': container_data['volume']
                }
            )
            
            if created:
                created_count += 1
                self.stdout.write(f"Created: {container}")
            else:
                # Update existing container if needed
                if container.description != container_data['description'] or container.volume != container_data['volume']:
                    container.description = container_data['description']
                    container.volume = container_data['volume']
                    container.save()
                    updated_count += 1
                    self.stdout.write(f"Updated: {container}")

        self.stdout.write(
            self.style.SUCCESS(
                f"Container types setup complete! "
                f"Created: {created_count}, Updated: {updated_count}, "
                f"Total: {ContainerType.objects.count()}"
            )
        )
