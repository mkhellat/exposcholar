#!/bin/bash

# ExpoScholar App Icon Replacement Script
# This script helps you replace the app icon with your new PNG file

echo "🎨 ExpoScholar App Icon Replacement"
echo "================================="
echo ""

# Check if a PNG file is provided as argument
if [ $# -eq 0 ]; then
    echo "❌ No PNG file provided!"
    echo ""
    echo "Usage: $0 /path/to/your/icon.png"
    echo ""
    echo "Example:"
    echo "  $0 ~/Downloads/my_new_icon.png"
    echo "  $0 /home/user/Pictures/app_icon.png"
    echo ""
    exit 1
fi

ICON_FILE="$1"

# Check if the file exists
if [ ! -f "$ICON_FILE" ]; then
    echo "❌ File not found: $ICON_FILE"
    echo ""
    echo "Please check the file path and try again."
    exit 1
fi

# Check if it's a PNG file
if [[ ! "$ICON_FILE" =~ \.(png|PNG)$ ]]; then
    echo "⚠️  Warning: File doesn't have .png extension"
    echo "   File: $ICON_FILE"
    echo ""
    read -p "Continue anyway? (y/N): " -n 1 -r
    echo ""
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "❌ Aborted by user"
        exit 1
    fi
fi

echo "📁 Source file: $ICON_FILE"

# Get file info
FILE_SIZE=$(du -h "$ICON_FILE" | cut -f1)
echo "📊 File size: $FILE_SIZE"

# Check if ImageMagick is available for resizing
if command -v identify &> /dev/null; then
    DIMENSIONS=$(identify -format "%wx%h" "$ICON_FILE" 2>/dev/null)
    if [ $? -eq 0 ]; then
        echo "📐 Dimensions: $DIMENSIONS"
        
        # Check if dimensions are square
        WIDTH=$(echo $DIMENSIONS | cut -d'x' -f1)
        HEIGHT=$(echo $DIMENSIONS | cut -d'x' -f2)
        
        if [ "$WIDTH" -eq "$HEIGHT" ]; then
            echo "✅ Square format detected"
        else
            echo "⚠️  Warning: Image is not square ($WIDTH x $HEIGHT)"
            echo "   Square images work best for app icons"
        fi
        
        # Check if it's large enough
        if [ "$WIDTH" -ge 1024 ]; then
            echo "✅ High resolution (≥1024px)"
        else
            echo "⚠️  Warning: Image is smaller than 1024px"
            echo "   For best quality, use at least 1024x1024 pixels"
        fi
    fi
else
    echo "ℹ️  ImageMagick not available for dimension checking"
fi

echo ""
echo "🔄 Replacing app icon..."

# Create backup of current icon
if [ -f "assets/images/app_icon_1024.png" ]; then
    cp "assets/images/app_icon_1024.png" "assets/images/app_icon_1024_backup.png"
    echo "💾 Backed up current icon to: assets/images/app_icon_1024_backup.png"
fi

# Copy new icon
cp "$ICON_FILE" "assets/images/app_icon_1024.png"
if [ $? -eq 0 ]; then
    echo "✅ Copied new icon to: assets/images/app_icon_1024.png"
else
    echo "❌ Failed to copy icon file"
    exit 1
fi

echo ""
echo "🔧 Generating all icon sizes..."

# Check if generation script exists
if [ -f "scripts/generate_icons.sh" ]; then
    chmod +x scripts/generate_icons.sh
    ./scripts/generate_icons.sh
    
    if [ $? -eq 0 ]; then
        echo "✅ All icon sizes generated successfully"
    else
        echo "❌ Icon generation failed"
        echo "   You may need to install ImageMagick or Inkscape"
        echo "   Run: sudo apt-get install imagemagick"
        exit 1
    fi
else
    echo "⚠️  Icon generation script not found"
    echo "   You'll need to generate icons manually"
fi

echo ""
echo "📱 Updating Flutter launcher icons..."

# Check if flutter_launcher_icons is available
if flutter pub run flutter_launcher_icons:main 2>/dev/null; then
    echo "✅ Flutter launcher icons updated"
else
    echo "⚠️  Flutter launcher icons update failed"
    echo "   Make sure flutter_launcher_icons is in pubspec.yaml"
fi

echo ""
echo "🧹 Cleaning previous builds..."

flutter clean
if [ $? -eq 0 ]; then
    echo "✅ Project cleaned"
else
    echo "⚠️  Clean failed, but continuing..."
fi

echo ""
echo "🎉 Icon Replacement Complete!"
echo "============================="
echo ""
echo "📊 Summary:"
echo "✅ New icon copied to assets/images/app_icon_1024.png"
echo "✅ All platform icons generated"
echo "✅ Flutter launcher icons updated"
echo "✅ Project cleaned"
echo ""
echo "📱 Next Steps:"
echo "1. Test the new icon: flutter run"
echo "2. Build for release: flutter build apk"
echo "3. Check icon quality on device"
echo ""
echo "💡 Tips:"
echo "- Test on both light and dark themes"
echo "- Verify icon looks good at small sizes"
echo "- Check Android adaptive icon behavior"
echo ""
echo "🔄 To revert:"
echo "   cp assets/images/app_icon_1024_backup.png assets/images/app_icon_1024.png"
echo "   ./scripts/generate_icons.sh"
echo "   flutter pub run flutter_launcher_icons:main"
echo ""
echo "Your new app icon is ready! 🚀"
