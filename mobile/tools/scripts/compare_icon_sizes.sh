#!/bin/bash

# Icon Size Comparison Script
# This script shows you the different optimized versions

echo "📊 ExpoScholar Icon Size Comparison"
echo "================================"
echo ""

echo "📁 Available optimized versions:"
echo ""

# Check file sizes
if [ -f "assets/images/app_icon_1024.png" ]; then
    SIZE=$(du -h "assets/images/app_icon_1024.png" | cut -f1)
    echo "✅ Current active: app_icon_1024.png ($SIZE)"
fi

if [ -f "assets/images/app_icon_max_size.png" ]; then
    SIZE=$(du -h "assets/images/app_icon_max_size.png" | cut -f1)
    echo "📐 Maximum size: app_icon_max_size.png ($SIZE) - 90% icon area"
fi

if [ -f "assets/images/app_icon_safe_padding.png" ]; then
    SIZE=$(du -h "assets/images/app_icon_safe_padding.png" | cut -f1)
    echo "🛡️ Safe padding: app_icon_safe_padding.png ($SIZE) - 80% icon area"
fi

if [ -f "assets/images/app_icon_android_adaptive.png" ]; then
    SIZE=$(du -h "assets/images/app_icon_android_adaptive.png" | cut -f1)
    echo "📱 Android adaptive: app_icon_android_adaptive.png ($SIZE) - 432x432"
fi

if [ -f "assets/images/app_icon_ios_optimized.png" ]; then
    SIZE=$(du -h "assets/images/app_icon_ios_optimized.png" | cut -f1)
    echo "🍎 iOS optimized: app_icon_ios_optimized.png ($SIZE) - 1024x1024"
fi

echo ""
echo "💡 Icon Size Guidelines:"
echo "========================"
echo ""
echo "📱 Android Adaptive Icons:"
echo "   - Icon should fill 66% of the canvas (safe area)"
echo "   - Maximum recommended: 90% of canvas"
echo "   - Minimum recommended: 60% of canvas"
echo ""
echo "🍎 iOS Icons:"
echo "   - Icon should fill 80% of the canvas (safe area)"
echo "   - Maximum recommended: 90% of canvas"
echo "   - Minimum recommended: 60% of canvas"
echo ""
echo "🌐 Web Icons:"
echo "   - Can use full canvas (100%)"
echo "   - Recommended: 80-90% for better visibility"
echo ""
echo "🔧 To switch versions:"
echo "====================="
echo ""
echo "For maximum size (90% icon area):"
echo "  cp assets/images/app_icon_max_size.png assets/images/app_icon_1024.png"
echo ""
echo "For safe padding (80% icon area):"
echo "  cp assets/images/app_icon_safe_padding.png assets/images/app_icon_1024.png"
echo ""
echo "For Android adaptive:"
echo "  cp assets/images/app_icon_android_adaptive.png assets/images/app_icon_1024.png"
echo ""
echo "Then run:"
echo "  ./generate_icons_from_png.sh"
echo "  flutter pub run flutter_launcher_icons:main"
echo "  flutter clean"
echo ""
echo "📊 Current Android icon file sizes:"
echo "==================================="
if [ -f "android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" ]; then
    SIZE=$(du -h "android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" | cut -f1)
    echo "✅ Android xxxhdpi: $SIZE"
fi
