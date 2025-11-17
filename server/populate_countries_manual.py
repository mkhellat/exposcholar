#!/usr/bin/env python3
"""
Manual script to populate countries
Run this script if countries are missing from the database
"""

import os
import sys
import django  # pyright: ignore[reportMissingImports]

# Setup Django
sys.path.append('/workspace')

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'config.settings.development')
django.setup()

from apps.exposcholar.models import Country

def populate_countries():
    countries_data = [
        # Top Global Countries  
        ('United States', 'US'), ('China', 'CN'), ('Japan', 'JP'), ('Germany', 'DE'),
        ('United Kingdom', 'GB'), ('India', 'IN'), ('France', 'FR'), ('Italy', 'IT'),
        ('Brazil', 'BR'), ('Canada', 'CA'), ('South Korea', 'KR'), ('Australia', 'AU'),
        ('Spain', 'ES'), ('Mexico', 'MX'), ('Indonesia', 'ID'), ('Netherlands', 'NL'),
        ('Saudi Arabia', 'SA'), ('Turkey', 'TR'), ('Taiwan', 'TW'), ('Switzerland', 'CH'),
        ('Poland', 'PL'), ('Belgium', 'BE'), ('Argentina', 'AR'), ('Sweden', 'SE'),
        ('Israel', 'IL'), ('Austria', 'AT'), ('Norway', 'NO'), ('Ireland', 'IE'),
        ('Thailand', 'TH'), ('Malaysia', 'MY'), ('Philippines', 'PH'), ('Singapore', 'SG'),
        ('Vietnam', 'VN'), ('Hong Kong', 'HK'), ('Iran', 'IR'), ('South Africa', 'ZA'),
        ('Chile', 'CL'), ('Peru', 'PE'), ('Colombia', 'CO'), ('Pakistan', 'PK'),
        ('Bangladesh', 'BD'), ('Ukraine', 'UA'), ('UAE', 'AE'), ('Egypt', 'EG'),
    ]

    created_count = 0
    for name, code in countries_data:
        country, created = Country.objects.get_or_create(
            name=name,
            defaults={'code': code}
        )
        if created:
            created_count += 1
            print(f'Created: {name}')

    print(f'Total countries created: {created_count}')
    print(f'Total countries in database: {Country.objects.count()}')
    
    return created_count

if __name__ == '__main__':
    populate_countries()
