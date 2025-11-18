#!/usr/bin/env python3
"""
Generate realistic expo-themed dummy images for camera emulation
"""
from PIL import Image, ImageDraw, ImageFont
import base64
import io
import random

def create_expo_booth_image(width, height, booth_type):
    """Create a realistic expo booth image"""
    # Create white background
    img = Image.new('RGB', (width, height), 'white')
    draw = ImageDraw.Draw(img)
    
    # Calculate center coordinates
    center_x, center_y = width // 2, height // 2
    
    # Draw booth structure
    if booth_type == 'court':
        # Court/legal booth
        draw.rectangle([10, 10, width-10, height-10], outline='#2c3e50', width=3)
        draw.rectangle([20, 20, width-20, height-20], fill='#ecf0f1', outline='#34495e', width=2)
        
        # Court symbol (scales of justice)
        # Draw scales
        draw.line([center_x-20, center_y-10, center_x+20, center_y-10], fill='#2c3e50', width=3)
        draw.line([center_x, center_y-10, center_x, center_y+20], fill='#2c3e50', width=3)
        # Draw scale pans
        draw.ellipse([center_x-25, center_y-15, center_x-15, center_y-5], outline='#2c3e50', width=2)
        draw.ellipse([center_x+15, center_y-15, center_x+25, center_y-5], outline='#2c3e50', width=2)
        
        # Add text
        try:
            font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 12)
        except:
            font = ImageFont.load_default()
        draw.text((center_x-30, center_y+25), "LEGAL SERVICES", fill='#2c3e50', font=font)
        
    elif booth_type == 'tech':
        # Technology booth
        draw.rectangle([10, 10, width-10, height-10], outline='#3498db', width=3)
        draw.rectangle([20, 20, width-20, height-20], fill='#ebf3fd', outline='#2980b9', width=2)
        
        # Tech symbols (circuit pattern)
        for i in range(3):
            y = 40 + i * 20
            draw.rectangle([30, y, 70, y+10], fill='#3498db')
            draw.rectangle([80, y, 120, y+10], fill='#3498db')
            draw.line([70, y+5, 80, y+5], fill='#3498db', width=2)
        
        # Add text
        try:
            font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 12)
        except:
            font = ImageFont.load_default()
        draw.text((center_x-40, center_y+25), "TECH SOLUTIONS", fill='#2980b9', font=font)
        
    elif booth_type == 'food':
        # Food & beverage booth
        draw.rectangle([10, 10, width-10, height-10], outline='#e74c3c', width=3)
        draw.rectangle([20, 20, width-20, height-20], fill='#fdf2f2', outline='#c0392b', width=2)
        
        # Food symbols (plate and utensils)
        draw.ellipse([center_x-15, center_y-10, center_x+15, center_y+10], outline='#e74c3c', width=2)
        draw.line([center_x-25, center_y-5, center_x-20, center_y], fill='#e74c3c', width=2)
        draw.line([center_x+20, center_y, center_x+25, center_y-5], fill='#e74c3c', width=2)
        
        # Add text
        try:
            font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 12)
        except:
            font = ImageFont.load_default()
        draw.text((center_x-35, center_y+25), "FOOD & BEVERAGE", fill='#c0392b', font=font)
        
    elif booth_type == 'health':
        # Health & wellness booth
        draw.rectangle([10, 10, width-10, height-10], outline='#27ae60', width=3)
        draw.rectangle([20, 20, width-20, height-20], fill='#eafaf1', outline='#229954', width=2)
        
        # Health symbol (cross)
        draw.line([center_x-10, center_y, center_x+10, center_y], fill='#27ae60', width=4)
        draw.line([center_x, center_y-10, center_x, center_y+10], fill='#27ae60', width=4)
        
        # Add text
        try:
            font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 12)
        except:
            font = ImageFont.load_default()
        draw.text((center_x-30, center_y+25), "HEALTH & WELLNESS", fill='#229954', font=font)
        
    elif booth_type == 'education':
        # Education booth
        draw.rectangle([10, 10, width-10, height-10], outline='#8e44ad', width=3)
        draw.rectangle([20, 20, width-20, height-20], fill='#f4ecf7', outline='#7d3c98', width=2)
        
        # Education symbol (book)
        draw.rectangle([center_x-15, center_y-10, center_x+15, center_y+10], outline='#8e44ad', width=2)
        draw.line([center_x-15, center_y, center_x+15, center_y], fill='#8e44ad', width=1)
        draw.line([center_x-15, center_y+5, center_x+15, center_y+5], fill='#8e44ad', width=1)
        
        # Add text
        try:
            font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 12)
        except:
            font = ImageFont.load_default()
        draw.text((center_x-25, center_y+25), "EDUCATION", fill='#7d3c98', font=font)
        
    elif booth_type == 'fashion':
        # Fashion booth
        draw.rectangle([10, 10, width-10, height-10], outline='#e67e22', width=3)
        draw.rectangle([20, 20, width-20, height-20], fill='#fef9e7', outline='#d68910', width=2)
        
        # Fashion symbol (hanger)
        draw.line([center_x-10, center_y-5, center_x+10, center_y-5], fill='#e67e22', width=3)
        draw.line([center_x, center_y-5, center_x, center_y+10], fill='#e67e22', width=3)
        draw.line([center_x-5, center_y+10, center_x+5, center_y+10], fill='#e67e22', width=3)
        
        # Add text
        try:
            font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 12)
        except:
            font = ImageFont.load_default()
        draw.text((center_x-25, center_y+25), "FASHION", fill='#d68910', font=font)
    
    return img

def create_expo_item_image(width, height, item_type):
    """Create a realistic expo item image"""
    # Create white background
    img = Image.new('RGB', (width, height), 'white')
    draw = ImageDraw.Draw(img)
    
    # Calculate center coordinates
    center_x, center_y = width // 2, height // 2
    
    if item_type == 'doll':
        # Doll/toy item
        
        # Doll body
        draw.ellipse([center_x-8, center_y-15, center_x+8, center_y-5], fill='#ffdbac', outline='#d4a574', width=2)
        draw.rectangle([center_x-6, center_y-5, center_x+6, center_y+10], fill='#ff6b6b', outline='#ee5a52', width=2)
        draw.rectangle([center_x-6, center_y+10, center_x+6, center_y+20], fill='#4ecdc4', outline='#45b7aa', width=2)
        
        # Doll face
        draw.ellipse([center_x-3, center_y-12, center_x-1, center_y-10], fill='#2c3e50')  # Left eye
        draw.ellipse([center_x+1, center_y-12, center_x+3, center_y-10], fill='#2c3e50')  # Right eye
        draw.arc([center_x-2, center_y-8, center_x+2, center_y-4], 0, 180, fill='#2c3e50', width=1)  # Smile
        
        # Add text
        try:
            font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 10)
        except:
            font = ImageFont.load_default()
        draw.text((center_x-15, center_y+25), "EXPO DOLL", fill='#2c3e50', font=font)
        
    elif item_type == 'box':
        # Product box
        
        # Box with perspective
        draw.polygon([(center_x-20, center_y-10), (center_x-10, center_y-20), (center_x+20, center_y-20), (center_x+10, center_y-10)], fill='#3498db', outline='#2980b9', width=2)
        draw.polygon([(center_x+10, center_y-10), (center_x+20, center_y-20), (center_x+20, center_y+10), (center_x+10, center_y)], fill='#2980b9', outline='#1f4e79', width=2)
        draw.polygon([(center_x-20, center_y-10), (center_x-10, center_y-20), (center_x-10, center_y+10), (center_x-20, center_y)], fill='#1f4e79', outline='#0f2f4f', width=2)
        
        # Add text
        try:
            font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 10)
        except:
            font = ImageFont.load_default()
        draw.text((center_x-15, center_y+15), "PRODUCT BOX", fill='#2c3e50', font=font)
        
    elif item_type == 'book':
        # Book item
        
        # Book
        draw.rectangle([center_x-15, center_y-10, center_x+15, center_y+10], fill='#e74c3c', outline='#c0392b', width=2)
        draw.line([center_x-15, center_y-5, center_x+15, center_y-5], fill='#c0392b', width=1)
        draw.line([center_x-15, center_y, center_x+15, center_y], fill='#c0392b', width=1)
        draw.line([center_x-15, center_y+5, center_x+15, center_y+5], fill='#c0392b', width=1)
        
        # Add text
        try:
            font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 10)
        except:
            font = ImageFont.load_default()
        draw.text((center_x-15, center_y+15), "EXPO BOOK", fill='#2c3e50', font=font)
        
    elif item_type == 'bottle':
        # Bottle item
        
        # Bottle
        draw.rectangle([center_x-8, center_y-15, center_x+8, center_y+5], fill='#27ae60', outline='#229954', width=2)
        draw.rectangle([center_x-6, center_y-17, center_x+6, center_y-15], fill='#27ae60', outline='#229954', width=2)
        draw.rectangle([center_x-4, center_y-19, center_x+4, center_y-17], fill='#27ae60', outline='#229954', width=2)
        
        # Add text
        try:
            font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 10)
        except:
            font = ImageFont.load_default()
        draw.text((center_x-15, center_y+10), "EXPO BOTTLE", fill='#2c3e50', font=font)
        
    elif item_type == 'badge':
        # Badge/medal item
        
        # Badge
        draw.ellipse([center_x-12, center_y-12, center_x+12, center_y+12], fill='#f39c12', outline='#e67e22', width=3)
        draw.ellipse([center_x-8, center_y-8, center_x+8, center_y+8], fill='#fff', outline='#e67e22', width=2)
        draw.text((center_x-3, center_y-3), "EXPO", fill='#e67e22', font=ImageFont.load_default())
        
        # Add text
        try:
            font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 10)
        except:
            font = ImageFont.load_default()
        draw.text((center_x-15, center_y+20), "EXPO BADGE", fill='#2c3e50', font=font)
        
    elif item_type == 'bag':
        # Bag item
        
        # Bag
        draw.rectangle([center_x-12, center_y-8, center_x+12, center_y+8], fill='#8e44ad', outline='#7d3c98', width=2)
        draw.rectangle([center_x-10, center_y-10, center_x+10, center_y-8], fill='#8e44ad', outline='#7d3c98', width=2)
        draw.line([center_x-8, center_y-10, center_x-8, center_y-12], fill='#7d3c98', width=2)
        draw.line([center_x+8, center_y-10, center_x+8, center_y-12], fill='#7d3c98', width=2)
        
        # Add text
        try:
            font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 10)
        except:
            font = ImageFont.load_default()
        draw.text((center_x-15, center_y+15), "EXPO BAG", fill='#2c3e50', font=font)
    
    return img

def image_to_base64(img):
    """Convert PIL image to base64 string"""
    buffer = io.BytesIO()
    img.save(buffer, format='JPEG', quality=85)
    img_bytes = buffer.getvalue()
    return base64.b64encode(img_bytes).decode('utf-8')

def main():
    """Generate all expo-themed dummy images"""
    booth_types = ['court', 'tech', 'food', 'health', 'education', 'fashion']
    item_types = ['doll', 'box', 'book', 'bottle', 'badge', 'bag']
    
    print("Generated expo booth images:")
    print("=" * 50)
    
    for i, booth_type in enumerate(booth_types, 1):
        img = create_expo_booth_image(100, 100, booth_type)
        base64_str = image_to_base64(img)
        
        print(f"// {booth_type.capitalize()} booth")
        print(f"'{base64_str}',")
        print()
        
        # Save as file for verification
        img.save(f'/tmp/expo_booth_{booth_type}.jpg')
    
    print("\nGenerated expo item images:")
    print("=" * 50)
    
    for i, item_type in enumerate(item_types, 1):
        img = create_expo_item_image(100, 100, item_type)
        base64_str = image_to_base64(img)
        
        print(f"// {item_type.capitalize()} item")
        print(f"'{base64_str}',")
        print()
        
        # Save as file for verification
        img.save(f'/tmp/expo_item_{item_type}.jpg')

if __name__ == '__main__':
    main()
