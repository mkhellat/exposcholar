#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Update Countries Django management command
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

from django.core.management.base import BaseCommand  # pyright: ignore[reportMissingImports]
from apps.exposcholar.models import Country


class Command(BaseCommand):
    help = 'Updates existing countries with flag emojis and system country status'

    def handle(self, *args, **options):
        # Country data with flags and regions
        countries_data = {
            # Top 30 Global Economies
            'United States': ('US', '🇺🇸', 'North America'),
            'China': ('CN', '🇨🇳', 'Asia'),
            'Japan': ('JP', '🇯🇵', 'Asia'),
            'Germany': ('DE', '🇩🇪', 'Europe'),
            'United Kingdom': ('GB', '🇬🇧', 'Europe'),
            'India': ('IN', '🇮🇳', 'Asia'),
            'France': ('FR', '🇫🇷', 'Europe'),
            'Italy': ('IT', '🇮🇹', 'Europe'),
            'Brazil': ('BR', '🇧🇷', 'South America'),
            'Canada': ('CA', '🇨🇦', 'North America'),
            'Russia': ('RU', '🇷🇺', 'Europe'),
            'South Korea': ('KR', '🇰🇷', 'Asia'),
            'Australia': ('AU', '🇦🇺', 'Oceania'),
            'Spain': ('ES', '🇪🇸', 'Europe'),
            'Mexico': ('MX', '🇲🇽', 'North America'),
            'Indonesia': ('ID', '🇮🇩', 'Asia'),
            'Netherlands': ('NL', '🇳🇱', 'Europe'),
            'Saudi Arabia': ('SA', '🇸🇦', 'Middle East'),
            'Turkey': ('TR', '🇹🇷', 'Europe'),
            'Taiwan': ('TW', '🇹🇼', 'Asia'),
            'Switzerland': ('CH', '🇨🇭', 'Europe'),
            'Poland': ('PL', '🇵🇱', 'Europe'),
            'Belgium': ('BE', '🇧🇪', 'Europe'),
            'Argentina': ('AR', '🇦🇷', 'South America'),
            'Sweden': ('SE', '🇸🇪', 'Europe'),
            'Israel': ('IL', '🇮🇱', 'Middle East'),
            'Austria': ('AT', '🇦🇹', 'Europe'),
            'Norway': ('NO', '🇳🇴', 'Europe'),
            'Ireland': ('IE', '🇮🇪', 'Europe'),
            'Nigeria': ('NG', '🇳🇬', 'Africa'),
            
            # Major EU Countries
            'Portugal': ('PT', '🇵🇹', 'Europe'),
            'Greece': ('GR', '🇬🇷', 'Europe'),
            'Czech Republic': ('CZ', '🇨🇿', 'Europe'),
            'Hungary': ('HU', '🇭🇺', 'Europe'),
            'Finland': ('FI', '🇫🇮', 'Europe'),
            'Denmark': ('DK', '🇩🇰', 'Europe'),
            'Slovakia': ('SK', '🇸🇰', 'Europe'),
            'Romania': ('RO', '🇷🇴', 'Europe'),
            'Bulgaria': ('BG', '🇧🇬', 'Europe'),
            'Croatia': ('HR', '🇭🇷', 'Europe'),
            'Slovenia': ('SI', '🇸🇮', 'Europe'),
            'Lithuania': ('LT', '🇱🇹', 'Europe'),
            'Latvia': ('LV', '🇱🇻', 'Europe'),
            'Estonia': ('EE', '🇪🇪', 'Europe'),
            'Luxembourg': ('LU', '🇱🇺', 'Europe'),
            'Malta': ('MT', '🇲🇹', 'Europe'),
            'Cyprus': ('CY', '🇨🇾', 'Europe'),
            'Albania': ('AL', '🇦🇱', 'Europe'),
            'Bosnia': ('BA', '🇧🇦', 'Europe'),
            'North Macedonia': ('MK', '🇲🇰', 'Europe'),
            'Montenegro': ('ME', '🇲🇪', 'Europe'),
            'Serbia': ('RS', '🇷🇸', 'Europe'),
            'Iceland': ('IS', '🇮🇸', 'Europe'),
            
            # Asian Pacific
            'Thailand': ('TH', '🇹🇭', 'Asia'),
            'Malaysia': ('MY', '🇲🇾', 'Asia'),
            'Philippines': ('PH', '🇵🇭', 'Asia'),
            'Singapore': ('SG', '🇸🇬', 'Asia'),
            'Vietnam': ('VN', '🇻🇳', 'Asia'),
            'Bangladesh': ('BD', '🇧🇩', 'Asia'),
            'Pakistan': ('PK', '🇵🇰', 'Asia'),
            'Sri Lanka': ('LK', '🇱🇰', 'Asia'),
            'Hong Kong': ('HK', '🇭🇰', 'Asia'),
            'Macau': ('MO', '🇲🇴', 'Asia'),
            'Mongolia': ('MN', '🇲🇳', 'Asia'),
            'Laos': ('LA', '🇱🇦', 'Asia'),
            'Cambodia': ('KH', '🇰🇭', 'Asia'),
            'Myanmar': ('MM', '🇲🇲', 'Asia'),
            'Nepal': ('NP', '🇳🇵', 'Asia'),
            'Afghanistan': ('AF', '🇦🇫', 'Asia'),
            'Maldives': ('MV', '🇲🇻', 'Asia'),
            'Fiji': ('FJ', '🇫🇯', 'Oceania'),
            'Papua New Guinea': ('PG', '🇵🇬', 'Oceania'),
            
            # Middle East
            'Iran': ('IR', '🇮🇷', 'Middle East'),
            'UAE': ('AE', '🇦🇪', 'Middle East'),
            'Qatar': ('QA', '🇶🇦', 'Middle East'),
            'Kuwait': ('KW', '🇰🇼', 'Middle East'),
            'Bahrain': ('BH', '🇧🇭', 'Middle East'),
            'Oman': ('OM', '🇴🇲', 'Middle East'),
            'Jordan': ('JO', '🇯🇴', 'Middle East'),
            'Lebanon': ('LB', '🇱🇧', 'Middle East'),
            'Syria': ('SY', '🇸🇾', 'Middle East'),
            'Iraq': ('IQ', '🇮🇶', 'Middle East'),
            'Yemen': ('YE', '🇾🇪', 'Middle East'),
            'Palestine': ('PS', '🇵🇸', 'Middle East'),
            
            # Africa
            'South Africa': ('ZA', '🇿🇦', 'Africa'),
            'Egypt': ('EG', '🇪🇬', 'Africa'),
            'Kenya': ('KE', '🇰🇪', 'Africa'),
            'Morocco': ('MA', '🇲🇦', 'Africa'),
            'Algeria': ('DZ', '🇩🇿', 'Africa'),
            'Tunisia': ('TN', '🇹🇳', 'Africa'),
            'Libya': ('LY', '🇱🇾', 'Africa'),
            'Ethiopia': ('ET', '🇪🇹', 'Africa'),
            'Ghana': ('GH', '🇬🇭', 'Africa'),
            'Uganda': ('UG', '🇺🇬', 'Africa'),
            'Tanzania': ('TZ', '🇹🇿', 'Africa'),
            'Senegal': ('SN', '🇸🇳', 'Africa'),
            'Madagascar': ('MG', '🇲🇬', 'Africa'),
            'Niger': ('NE', '🇳🇪', 'Africa'),
            'Burkina Faso': ('BF', '🇧🇫', 'Africa'),
            'Mali': ('ML', '🇲🇱', 'Africa'),
            'Malawi': ('MW', '🇲🇼', 'Africa'),
            'Zambia': ('ZM', '🇿🇲', 'Africa'),
            'Zimbabwe': ('ZW', '🇿🇼', 'Africa'),
            'Botswana': ('BW', '🇧🇼', 'Africa'),
            'Namibia': ('NA', '🇳🇦', 'Africa'),
            'Mauritius': ('MU', '🇲🇺', 'Africa'),
            'Seychelles': ('SC', '🇸🇨', 'Africa'),
            'Mauritania': ('MR', '🇲🇷', 'Africa'),
            'Djibouti': ('DJ', '🇩🇯', 'Africa'),
            'Somalia': ('SO', '🇸🇴', 'Africa'),
            'Comoros': ('KM', '🇰🇲', 'Africa'),
            
            # Americas
            'Chile': ('CL', '🇨🇱', 'South America'),
            'Peru': ('PE', '🇵🇪', 'South America'),
            'Colombia': ('CO', '🇨🇴', 'South America'),
            'Venezuela': ('VE', '🇻🇪', 'South America'),
            'Ecuador': ('EC', '🇪🇨', 'South America'),
            'Bolivia': ('BO', '🇧🇴', 'South America'),
            'Paraguay': ('PY', '🇵🇾', 'South America'),
            'Uruguay': ('UY', '🇺🇾', 'South America'),
            'Guatemala': ('GT', '🇬🇹', 'Central America'),
            'Honduras': ('HN', '🇭🇳', 'Central America'),
            'Nicaragua': ('NI', '🇳🇮', 'Central America'),
            'Costa Rica': ('CR', '🇨🇷', 'Central America'),
            'Panama': ('PA', '🇵🇦', 'Central America'),
            'Cuba': ('CU', '🇨🇺', 'Caribbean'),
            'Jamaica': ('JM', '🇯🇲', 'Caribbean'),
            'Haiti': ('HT', '🇭🇹', 'Caribbean'),
            'Dominican Republic': ('DO', '🇩🇴', 'Caribbean'),
            'Puerto Rico': ('PR', '🇵🇷', 'Caribbean'),
            'Trinidad and Tobago': ('TT', '🇹🇹', 'Caribbean'),
            'Barbados': ('BB', '🇧🇧', 'Caribbean'),
            'Guyana': ('GY', '🇬🇾', 'South America'),
            'Suriname': ('SR', '🇸🇷', 'South America'),
            'Belize': ('BZ', '🇧🇿', 'Central America'),
            'El Salvador': ('SV', '🇸🇻', 'Central America'),
            'Dominica': ('DM', '🇩🇲', 'Caribbean'),
            'Grenada': ('GD', '🇬🇩', 'Caribbean'),
            'Saint Lucia': ('LC', '🇱🇨', 'Caribbean'),
            'Saint Vincent': ('VC', '🇻🇨', 'Caribbean'),
            'Antigua': ('AG', '🇦🇬', 'Caribbean'),
            'Saint Kitts': ('KN', '🇰🇳', 'Caribbean'),
            
            # Central Asia & Caucasus
            'Uzbekistan': ('UZ', '🇺🇿', 'Central Asia'),
            'Kazakhstan': ('KZ', '🇰🇿', 'Central Asia'),
            'Kyrgyzstan': ('KG', '🇰🇬', 'Central Asia'),
            'Tajikistan': ('TJ', '🇹🇯', 'Central Asia'),
            'Turkmenistan': ('TM', '🇹🇲', 'Central Asia'),
            'Armenia': ('AM', '🇦🇲', 'Caucasus'),
            'Azerbaijan': ('AZ', '🇦🇿', 'Caucasus'),
            'Georgia': ('GE', '🇬🇪', 'Caucasus'),
            'Belarus': ('BY', '🇧🇾', 'Europe'),
            'Moldova': ('MD', '🇲🇩', 'Europe'),
            'Ukraine': ('UA', '🇺🇦', 'Europe'),
            'Greenland': ('GL', '🇬🇱', 'North America'),
        }

        updated_count = 0
        for country in Country.objects.all():
            if country.name in countries_data:
                code, flag_emoji, region = countries_data[country.name]
                country.code = code
                country.flag_emoji = flag_emoji
                country.region = region
                country.is_system_country = True
                country.is_active = True
                country.save()
                updated_count += 1

        self.stdout.write(
            self.style.SUCCESS(f'Successfully updated {updated_count} countries with flags and system status')
        )
        self.stdout.write(f'Total countries in database: {Country.objects.count()}')
        self.stdout.write(f'System countries: {Country.objects.filter(is_system_country=True).count()}')
        self.stdout.write(f'User countries: {Country.objects.filter(created_by__isnull=False).count()}')
