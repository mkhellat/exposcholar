#!/usr/bin/env bash
set -euo pipefail

# Simple release helper for ExpoScholar (Android)
# - Builds release APK & AAB
# - Generates SHA256 checksums
# - Prints git tagging commands

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
MOBILE_DIR="$ROOT_DIR/mobile"
OUT_APK="$MOBILE_DIR/build/app/outputs/flutter-apk/app-release.apk"
OUT_AAB="$MOBILE_DIR/build/app/outputs/bundle/release/app-release.aab"

echo "[1/4] Cleaning project..."
cd "$MOBILE_DIR"
flutter clean
flutter pub get

echo "[2/4] Building signed release APK..."
flutter build apk --release

echo "[3/4] Building signed release AAB..."
flutter build appbundle --release

echo "[4/4] Generating SHA256 checksums..."
if command -v shasum >/dev/null 2>&1; then
  SHASUM_CMD="shasum -a 256"
elif command -v sha256sum >/dev/null 2>&1; then
  SHASUM_CMD="sha256sum"
else
  echo "No SHA256 utility found (shasum/sha256sum). Skipping checksums." >&2
  SHASUM_CMD=""
fi

if [[ -n "$SHASUM_CMD" ]]; then
  echo "APK: $OUT_APK"
  $SHASUM_CMD "$OUT_APK" || true
  echo "AAB: $OUT_AAB"
  $SHASUM_CMD "$OUT_AAB" || true
fi

VERSION_LINE=$(grep -E '^version:' pubspec.yaml | head -1 | awk '{print $2}')
TAG="v${VERSION_LINE%%+*}"

echo
echo "Release artifacts ready:"
echo " - $OUT_APK"
echo " - $OUT_AAB"
echo
echo "Next steps:"
echo "  1) Tag the release:"
echo "     git tag -a ${TAG} -m \"${TAG}\" && git push --tags"
echo "  2) Create GitHub release and upload APK/AAB and paste CHANGELOG notes"
echo "  3) Optionally attach checksums printed above"


