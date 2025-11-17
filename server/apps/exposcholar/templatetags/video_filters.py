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

