#!/usr/bin/env python3
# -*- coding: utf-8 -*-
#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Populate Countries Manual module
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
