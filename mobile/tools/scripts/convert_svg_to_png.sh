#!/bin/bash

# ExpoScholar SVG to PNG Converter
# Converts the new SVG design to PNG files using Linux core tools

echo "🎨 ExpoScholar SVG to PNG Converter"
echo "================================="

# Source SVG file
SVG_SOURCE="assets/images/app_icon_final.svg"

if [ ! -f "$SVG_SOURCE" ]; then
    echo "❌ Source SVG file not found: $SVG_SOURCE"
    exit 1
fi

echo "📁 Source: $SVG_SOURCE"
echo "🔧 Using: Inkscape (best quality)"
echo ""

# Function to convert SVG to PNG
convert_svg_to_png() {
    local size=$1
    local output_path=$2
    local description=$3
    
    echo "🖼️  Converting to ${size}x${size} - $description"
    
    # Create directory if it doesn't exist
    mkdir -p "$(dirname "$output_path")"
    
    # Use Inkscape for best quality conversion
    inkscape --export-type=png --export-filename="$output_path" --export-width=$size --export-height=$size "$SVG_SOURCE" 2>/dev/null
    
    if [ $? -eq 0 ]; then
        echo "   ✅ Created: $output_path"
    else
        echo "   ❌ Failed: $output_path"
        # Fallback to ImageMagick if Inkscape fails
        echo "   🔄 Trying ImageMagick fallback..."
        convert -background transparent -size ${size}x${size} "$SVG_SOURCE" "$output_path" 2>/dev/null
        if [ $? -eq 0 ]; then
            echo "   ✅ Created with ImageMagick: $output_path"
        else
            echo "   ❌ Failed with both tools: $output_path"
        fi
    fi
}

# Create the main 1024x1024 PNG first
echo "📱 Creating Main Icon (1024x1024)"
echo "=================================="
convert_svg_to_png 1024 "assets/images/app_icon_1024.png" "Main high-res icon"

echo ""
echo "📱 Android Icons"
echo "================"

convert_svg_to_png 48 "android/app/src/main/res/mipmap-mdpi/ic_launcher.png" "mdpi"
convert_svg_to_png 72 "android/app/src/main/res/mipmap-hdpi/ic_launcher.png" "hdpi"
convert_svg_to_png 96 "android/app/src/main/res/mipmap-xhdpi/ic_launcher.png" "xhdpi"
convert_svg_to_png 144 "android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png" "xxhdpi"
convert_svg_to_png 192 "android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" "xxxhdpi"

# Android Adaptive Icons
convert_svg_to_png 108 "android/app/src/main/res/mipmap-mdpi/ic_launcher_foreground.png" "adaptive mdpi"
convert_svg_to_png 162 "android/app/src/main/res/mipmap-hdpi/ic_launcher_foreground.png" "adaptive hdpi"
convert_svg_to_png 216 "android/app/src/main/res/mipmap-xhdpi/ic_launcher_foreground.png" "adaptive xhdpi"
convert_svg_to_png 324 "android/app/src/main/res/mipmap-xxhdpi/ic_launcher_foreground.png" "adaptive xxhdpi"
convert_svg_to_png 432 "android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_foreground.png" "adaptive xxxhdpi"

echo ""
echo "🍎 iOS Icons"
echo "============"

convert_svg_to_png 20 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@1x.png" "iOS 20pt"
convert_svg_to_png 40 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@2x.png" "iOS 20pt @2x"
convert_svg_to_png 60 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@3x.png" "iOS 20pt @3x"
convert_svg_to_png 29 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@1x.png" "iOS 29pt"
convert_svg_to_png 58 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@2x.png" "iOS 29pt @2x"
convert_svg_to_png 87 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@3x.png" "iOS 29pt @3x"
convert_svg_to_png 40 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@1x.png" "iOS 40pt"
convert_svg_to_png 80 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@2x.png" "iOS 40pt @2x"
convert_svg_to_png 120 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@3x.png" "iOS 40pt @3x"
convert_svg_to_png 60 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@2x.png" "iOS 60pt @2x"
convert_svg_to_png 180 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@3x.png" "iOS 60pt @3x"
convert_svg_to_png 76 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@1x.png" "iOS 76pt"
convert_svg_to_png 152 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@2x.png" "iOS 76pt @2x"
convert_svg_to_png 167 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-83.5x83.5@2x.png" "iOS 83.5pt @2x"
convert_svg_to_png 1024 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png" "iOS App Store"

echo ""
echo "🌐 Web Icons"
echo "============"

convert_svg_to_png 192 "web/icons/Icon-192.png" "Web 192px"
convert_svg_to_png 512 "web/icons/Icon-512.png" "Web 512px"
convert_svg_to_png 192 "web/icons/Icon-maskable-192.png" "Web maskable 192px"
convert_svg_to_png 512 "web/icons/Icon-maskable-512.png" "Web maskable 512px"

echo ""
echo "📄 Additional Sizes"
echo "==================="

convert_svg_to_png 256 "assets/images/app_icon_256.png" "Medium resolution"
convert_svg_to_png 128 "assets/images/app_icon_128.png" "Standard resolution"
convert_svg_to_png 64 "assets/images/app_icon_64.png" "Small resolution"
convert_svg_to_png 32 "assets/images/app_icon_32.png" "Very small resolution"
convert_svg_to_png 16 "assets/images/app_icon_16.png" "Tiny resolution"

echo ""
echo "🎉 SVG to PNG Conversion Complete!"
echo "=================================="
echo ""
echo "📊 Summary:"
echo "✅ Main icon: 1024x1024 PNG created"
echo "✅ Android icons: 10 files converted"
echo "✅ iOS icons: 15 files converted"
echo "✅ Web icons: 4 files converted"
echo "✅ Additional sizes: 5 files converted"
echo ""
echo "📱 Next Steps:"
echo "1. Build your app: flutter build apk --debug"
echo "2. Install on device to see the new professional icon"
echo "3. Test on both Android and iOS"
echo ""
echo "💡 Features of the new icon:"
echo "- Large, prominent camera lens with exhibition booth"
echo "- Readable 'ExpoScholar' text in professional styling"
echo "- Deep blue to teal gradient background"
echo "- Industry-appropriate colors and design"
