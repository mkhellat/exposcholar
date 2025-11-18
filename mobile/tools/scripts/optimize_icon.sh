#!/bin/bash

# ExpoScholar Icon Optimizer
# This script optimizes your PNG icon for mobile app icon requirements

echo "🎨 ExpoScholar Icon Optimizer"
echo "=========================="
echo ""

# Check if ImageMagick is installed
if ! command -v convert &> /dev/null; then
    echo "❌ ImageMagick is not installed. Please install it first:"
    echo "   sudo apt-get install imagemagick  # Ubuntu/Debian"
    exit 1
fi

# Source PNG file
SOURCE_PNG="assets/images/app_icon_1024.png"

if [ ! -f "$SOURCE_PNG" ]; then
    echo "❌ Source PNG file not found: $SOURCE_PNG"
    exit 1
fi

echo "📁 Source: $SOURCE_PNG"

# Create optimized versions
echo ""
echo "🔧 Creating optimized icon versions..."

# 1. Create a version with proper padding for Android adaptive icons
echo "📱 Creating Android adaptive icon version..."
convert "$SOURCE_PNG" -resize 432x432 -gravity center -background transparent -extent 432x432 "assets/images/app_icon_android_adaptive.png"

# 2. Create a version optimized for iOS (with safe area)
echo "🍎 Creating iOS optimized version..."
convert "$SOURCE_PNG" -resize 1024x1024 -gravity center -background transparent -extent 1024x1024 "assets/images/app_icon_ios_optimized.png"

# 3. Create a version with maximum icon area (90% of canvas)
echo "📐 Creating maximum size version..."
convert "$SOURCE_PNG" -resize 922x922 -gravity center -background transparent -extent 1024x1024 "assets/images/app_icon_max_size.png"

# 4. Create a version with safe padding (80% of canvas)
echo "🛡️ Creating safe padding version..."
convert "$SOURCE_PNG" -resize 820x820 -gravity center -background transparent -extent 1024x1024 "assets/images/app_icon_safe_padding.png"

echo ""
echo "📊 Icon optimization complete!"
echo "=============================="
echo ""
echo "Created optimized versions:"
echo "✅ Android adaptive: assets/images/app_icon_android_adaptive.png (432x432)"
echo "✅ iOS optimized: assets/images/app_icon_ios_optimized.png (1024x1024)"
echo "✅ Maximum size: assets/images/app_icon_max_size.png (922x922 icon on 1024x1024 canvas)"
echo "✅ Safe padding: assets/images/app_icon_safe_padding.png (820x820 icon on 1024x1024 canvas)"
echo ""
echo "💡 Recommendations:"
echo "- Use 'maximum size' for Android (90% icon area)"
echo "- Use 'safe padding' for iOS (80% icon area)"
echo "- Use 'Android adaptive' for Android adaptive icons"
echo ""
echo "🔧 Next steps:"
echo "1. Choose which version looks best"
echo "2. Copy it to assets/images/app_icon_1024.png"
echo "3. Run ./generate_icons_from_png.sh"
echo "4. Run flutter pub run flutter_launcher_icons:main"
