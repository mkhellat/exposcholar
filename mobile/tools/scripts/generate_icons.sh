#!/bin/bash

# ExpoScholar App Icon Generator
# This script generates all required icon sizes from the SVG source

echo "🎨 ExpoScholar App Icon Generator"
echo "=============================="

# Check if ImageMagick is installed
if ! command -v convert &> /dev/null; then
    echo "❌ ImageMagick is not installed. Please install it first:"
    echo "   sudo apt-get install imagemagick  # Ubuntu/Debian"
    echo "   brew install imagemagick          # macOS"
    echo "   pacman -S imagemagick             # Arch Linux"
    exit 1
fi

# Check if Inkscape is installed (for better SVG conversion)
if ! command -v inkscape &> /dev/null; then
    echo "⚠️  Inkscape not found. Using ImageMagick for SVG conversion (lower quality)."
    echo "   For better results, install Inkscape:"
    echo "   sudo apt-get install inkscape     # Ubuntu/Debian"
    echo "   brew install inkscape             # macOS"
    echo "   pacman -S inkscape                # Arch Linux"
    USE_INKSCAPE=false
else
    USE_INKSCAPE=true
fi

# Source SVG file
SVG_SOURCE="assets/images/app_icon_simple.svg"

if [ ! -f "$SVG_SOURCE" ]; then
    echo "❌ Source SVG file not found: $SVG_SOURCE"
    exit 1
fi

echo "📁 Source: $SVG_SOURCE"
echo "🔧 Using: $([ "$USE_INKSCAPE" = true ] && echo "Inkscape" || echo "ImageMagick")"
echo ""

# Function to generate icon
generate_icon() {
    local size=$1
    local output_path=$2
    local description=$3
    
    echo "🖼️  Generating ${size}x${size} - $description"
    
    # Create directory if it doesn't exist
    mkdir -p "$(dirname "$output_path")"
    
    if [ "$USE_INKSCAPE" = true ]; then
        # Use Inkscape for better quality
        inkscape --export-type=png --export-filename="$output_path" --export-width=$size --export-height=$size "$SVG_SOURCE" 2>/dev/null
    else
        # Use ImageMagick
        convert -background transparent -size ${size}x${size} "$SVG_SOURCE" "$output_path"
    fi
    
    if [ $? -eq 0 ]; then
        echo "   ✅ Created: $output_path"
    else
        echo "   ❌ Failed: $output_path"
    fi
}

# Android Icons
echo "📱 Android Icons"
echo "================"

generate_icon 48 "android/app/src/main/res/mipmap-mdpi/ic_launcher.png" "mdpi"
generate_icon 72 "android/app/src/main/res/mipmap-hdpi/ic_launcher.png" "hdpi"
generate_icon 96 "android/app/src/main/res/mipmap-xhdpi/ic_launcher.png" "xhdpi"
generate_icon 144 "android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png" "xxhdpi"
generate_icon 192 "android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" "xxxhdpi"

# Android Adaptive Icons
generate_icon 108 "android/app/src/main/res/mipmap-mdpi/ic_launcher_foreground.png" "adaptive mdpi"
generate_icon 162 "android/app/src/main/res/mipmap-hdpi/ic_launcher_foreground.png" "adaptive hdpi"
generate_icon 216 "android/app/src/main/res/mipmap-xhdpi/ic_launcher_foreground.png" "adaptive xhdpi"
generate_icon 324 "android/app/src/main/res/mipmap-xxhdpi/ic_launcher_foreground.png" "adaptive xxhdpi"
generate_icon 432 "android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_foreground.png" "adaptive xxxhdpi"

echo ""
echo "🍎 iOS Icons"
echo "============"

# iOS Icons
generate_icon 20 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@1x.png" "iOS 20pt"
generate_icon 40 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@2x.png" "iOS 20pt @2x"
generate_icon 60 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@3x.png" "iOS 20pt @3x"
generate_icon 29 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@1x.png" "iOS 29pt"
generate_icon 58 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@2x.png" "iOS 29pt @2x"
generate_icon 87 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@3x.png" "iOS 29pt @3x"
generate_icon 40 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@1x.png" "iOS 40pt"
generate_icon 80 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@2x.png" "iOS 40pt @2x"
generate_icon 120 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@3x.png" "iOS 40pt @3x"
generate_icon 60 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@2x.png" "iOS 60pt @2x"
generate_icon 180 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@3x.png" "iOS 60pt @3x"
generate_icon 76 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@1x.png" "iOS 76pt"
generate_icon 152 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@2x.png" "iOS 76pt @2x"
generate_icon 167 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-83.5x83.5@2x.png" "iOS 83.5pt @2x"
generate_icon 1024 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png" "iOS App Store"

echo ""
echo "🌐 Web Icons"
echo "============"

generate_icon 192 "web/icons/Icon-192.png" "Web 192px"
generate_icon 512 "web/icons/Icon-512.png" "Web 512px"
generate_icon 192 "web/icons/Icon-maskable-192.png" "Web maskable 192px"
generate_icon 512 "web/icons/Icon-maskable-512.png" "Web maskable 512px"

echo ""
echo "📄 Additional Sizes"
echo "==================="

generate_icon 1024 "assets/images/app_icon_1024.png" "High-res source"
generate_icon 256 "assets/images/app_icon_256.png" "Medium resolution"
generate_icon 128 "assets/images/app_icon_128.png" "Standard resolution"
generate_icon 64 "assets/images/app_icon_64.png" "Small resolution"
generate_icon 32 "assets/images/app_icon_32.png" "Very small resolution"
generate_icon 16 "assets/images/app_icon_16.png" "Tiny resolution"

echo ""
echo "🎉 Icon Generation Complete!"
echo "============================"
echo ""
echo "📊 Summary:"
echo "✅ Android icons: 10 files"
echo "✅ iOS icons: 15 files"
echo "✅ Web icons: 4 files"
echo "✅ Additional sizes: 6 files"
echo ""
echo "📱 Next Steps:"
echo "1. Test the icons on your devices"
echo "2. Update app metadata if needed"
echo "3. Build and deploy your app"
echo ""
echo "💡 Tips:"
echo "- Icons look best on devices with the new design"
echo "- Test on both light and dark backgrounds"
echo "- Consider adding a launch screen with the same design"
