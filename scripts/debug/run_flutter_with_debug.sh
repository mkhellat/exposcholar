#!/bin/bash

set -euo pipefail

MOBILE_DIR="${MOBILE_DIR:-mobile}"
FLUTTER_BIN="${FLUTTER_BIN:-flutter}"
LOG_FILE="${DEBUG_LOG_FILE:-flutter_debug_output.log}"
EXTRA_ARGS=("$@")

if [[ ! -d "$MOBILE_DIR" ]]; then
    echo "Flutter project directory not found: $MOBILE_DIR"
    exit 1
fi

echo "🚀 Starting Flutter app with verbose logging"
echo "📄 Logs will be written to: $LOG_FILE"
echo ""

pushd "$MOBILE_DIR" >/dev/null

"$FLUTTER_BIN" run --verbose "${EXTRA_ARGS[@]}" 2>&1 | tee "../$LOG_FILE"

popd >/dev/null

cat <<EOF

✅ Debug output saved to: $LOG_FILE
🔍 Look for markers such as:
   🚀 [SYNC DEBUG] - Main sync process
   🏢 [SYNC DEBUG] - Booth sync
   🔄 [SYNC DEBUG] - Item sync
   🗄️ [DB DEBUG]  - Database operations
   📊 [SYNC DEBUG] - Pending data counts
EOF
