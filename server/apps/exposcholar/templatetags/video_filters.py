#!/usr/bin/env python
# -*- coding: utf-8 -*-
#
# Django template tags for templatetags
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
Template filters for video MIME type detection
"""
from django import template

register = template.Library()


@register.filter
def video_mime_type(video_url):
    """
    Get the MIME type for a video file based on its extension.
    
    Args:
        video_url: The URL or path to the video file
        
    Returns:
        The MIME type string (e.g., 'video/mp4', 'video/x-matroska')
    """
    if not video_url:
        return 'video/mp4'  # Default
    
    video_url_lower = str(video_url).lower()
    
    # Map file extensions to MIME types
    if video_url_lower.endswith('.mp4'):
        return 'video/mp4'
    elif video_url_lower.endswith('.mkv'):
        return 'video/x-matroska'
    elif video_url_lower.endswith('.webm'):
        return 'video/webm'
    elif video_url_lower.endswith('.mov'):
        return 'video/quicktime'
    elif video_url_lower.endswith('.avi'):
        return 'video/x-msvideo'
    elif video_url_lower.endswith('.m4v'):
        return 'video/x-m4v'
    else:
        # Default to mp4 for unknown extensions
        return 'video/mp4'

