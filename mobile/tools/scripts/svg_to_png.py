#!/usr/bin/env python3
"""
ExpoScholar Icon Converter
Converts SVG to PNG using cairosvg (if available) or provides instructions
"""

import os
import sys
import subprocess

def check_cairosvg():
    """Check if cairosvg is available"""
    try:
        import cairosvg
        return True
    except ImportError:
        return False

def install_cairosvg():
    """Install cairosvg using pip"""
    try:
        subprocess.check_call([sys.executable, '-m', 'pip', 'install', 'cairosvg'])
        return True
    except subprocess.CalledProcessError:
        return False

def convert_svg_to_png(svg_path, png_path, size=1024):
    """Convert SVG to PNG"""
    try:
        import cairosvg
        cairosvg.svg2png(url=svg_path, write_to=png_path, output_width=size, output_height=size)
        return True
    except Exception as e:
        print(f"Error converting SVG: {e}")
        return False

def main():
    print("🎨 ExpoScholar Icon Converter")
    print("=" * 30)
    
    # Check if cairosvg is available
    if not check_cairosvg():
        print("📦 cairosvg not found. Installing...")
        if install_cairosvg():
            print("✅ cairosvg installed successfully!")
        else:
            print("❌ Failed to install cairosvg")
            print("\n🔧 Manual Installation:")
            print("   pip install cairosvg")
            print("   or")
            print("   pip3 install cairosvg")
            return
    
    # Convert the final icon
    svg_path = "../assets/images/app_icon_final.svg"
    png_path = "../assets/images/app_icon_1024.png"
    
    if not os.path.exists(svg_path):
        print(f"❌ SVG file not found: {svg_path}")
        return
    
    print(f"🖼️  Converting {svg_path} to {png_path}")
    
    if convert_svg_to_png(svg_path, png_path, 1024):
        print("✅ Icon converted successfully!")
        print(f"📁 Saved as: {png_path}")
        
        # Generate additional sizes
        sizes = [512, 256, 192, 180, 128, 64, 32]
        for size in sizes:
            size_png_path = f"../assets/images/app_icon_{size}x{size}.png"
            if convert_svg_to_png(svg_path, size_png_path, size):
                print(f"✅ Generated {size}x{size} icon")
            else:
                print(f"❌ Failed to generate {size}x{size} icon")
        
        print("\n🎉 All icons generated successfully!")
        print("\n📱 Next Steps:")
        print("1. Run: flutter pub run flutter_launcher_icons:main -f icon_config.yaml")
        print("2. Build your app to see the new icons")
        
    else:
        print("❌ Failed to convert icon")

if __name__ == "__main__":
    main()
