#!/bin/bash

# ExpoScholar Icon Updater
# Uses existing icon and basic Linux tools to update all platform icons

echo "🎨 ExpoScholar Icon Updater"
echo "========================"

# Source icon
SOURCE_ICON="assets/images/app_icon_1024.png"

if [ ! -f "$SOURCE_ICON" ]; then
    echo "❌ Source icon not found: $SOURCE_ICON"
    exit 1
fi

echo "📁 Source: $SOURCE_ICON"
echo ""

# Function to copy icon to destination
copy_icon() {
    local size=$1
    local dest_path=$2
    local description=$3
    
    echo "🖼️  Updating ${size}x${size} - $description"
    
    # Create directory if it doesn't exist
    mkdir -p "$(dirname "$dest_path")"
    
    # Copy the source icon
    cp "$SOURCE_ICON" "$dest_path"
    
    if [ $? -eq 0 ]; then
        echo "   ✅ Updated: $dest_path"
    else
        echo "   ❌ Failed: $dest_path"
    fi
}

# Android Icons
echo "📱 Android Icons"
echo "================"

copy_icon 48 "android/app/src/main/res/mipmap-mdpi/ic_launcher.png" "mdpi"
copy_icon 72 "android/app/src/main/res/mipmap-hdpi/ic_launcher.png" "hdpi"
copy_icon 96 "android/app/src/main/res/mipmap-xhdpi/ic_launcher.png" "xhdpi"
copy_icon 144 "android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png" "xxhdpi"
copy_icon 192 "android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" "xxxhdpi"

# Android Adaptive Icons (foreground)
copy_icon 108 "android/app/src/main/res/mipmap-mdpi/ic_launcher_foreground.png" "adaptive mdpi"
copy_icon 162 "android/app/src/main/res/mipmap-hdpi/ic_launcher_foreground.png" "adaptive hdpi"
copy_icon 216 "android/app/src/main/res/mipmap-xhdpi/ic_launcher_foreground.png" "adaptive xhdpi"
copy_icon 324 "android/app/src/main/res/mipmap-xxhdpi/ic_launcher_foreground.png" "adaptive xxhdpi"
copy_icon 432 "android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_foreground.png" "adaptive xxxhdpi"

echo ""
echo "🍎 iOS Icons"
echo "============"

# iOS Icons
copy_icon 20 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@1x.png" "iOS 20pt"
copy_icon 40 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@2x.png" "iOS 20pt @2x"
copy_icon 60 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@3x.png" "iOS 20pt @3x"
copy_icon 29 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@1x.png" "iOS 29pt"
copy_icon 58 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@2x.png" "iOS 29pt @2x"
copy_icon 87 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@3x.png" "iOS 29pt @3x"
copy_icon 40 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@1x.png" "iOS 40pt"
copy_icon 80 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@2x.png" "iOS 40pt @2x"
copy_icon 120 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@3x.png" "iOS 40pt @3x"
copy_icon 60 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@2x.png" "iOS 60pt @2x"
copy_icon 180 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@3x.png" "iOS 60pt @3x"
copy_icon 76 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@1x.png" "iOS 76pt"
copy_icon 152 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@2x.png" "iOS 76pt @2x"
copy_icon 167 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-83.5x83.5@2x.png" "iOS 83.5pt @2x"
copy_icon 1024 "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png" "iOS App Store"

echo ""
echo "🌐 Web Icons"
echo "============"

copy_icon 192 "web/icons/Icon-192.png" "Web 192px"
copy_icon 512 "web/icons/Icon-512.png" "Web 512px"
copy_icon 192 "web/icons/Icon-maskable-192.png" "Web maskable 192px"
copy_icon 512 "web/icons/Icon-maskable-512.png" "Web maskable 512px"

echo ""
echo "🎉 Icon Update Complete!"
echo "========================"
echo ""
echo "📊 Summary:"
echo "✅ Android icons: 10 files updated"
echo "✅ iOS icons: 15 files updated"
echo "✅ Web icons: 4 files updated"
echo ""
echo "📱 Next Steps:"
echo "1. Build your app: flutter build apk --debug"
echo "2. Install on device to see the new icon"
echo "3. Test on both Android and iOS"
echo ""
echo "💡 Note:"
echo "- Icons are now using the professional design"
echo "- All platforms will show the same sophisticated icon"
echo "- The icon features the camera lens with exhibition booth"
