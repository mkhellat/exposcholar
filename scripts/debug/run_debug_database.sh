#!/bin/bash

set -euo pipefail

MOBILE_DIR="${MOBILE_DIR:-mobile}"
FLUTTER_BIN="${FLUTTER_BIN:-flutter}"
ENTRYPOINT="${ENTRYPOINT:-debug/debug_database.dart}"
EXTRA_ARGS=("$@")

if [[ ! -d "$MOBILE_DIR" ]]; then
    echo "Flutter project directory not found: $MOBILE_DIR"
    exit 1
fi

pushd "$MOBILE_DIR" >/dev/null

echo "🔧 Running database debug target: $ENTRYPOINT"
echo "Command: $FLUTTER_BIN run -t $ENTRYPOINT ${EXTRA_ARGS[*]}"

"$FLUTTER_BIN" run -t "$ENTRYPOINT" "${EXTRA_ARGS[@]}"

popd >/dev/null

echo "✅ Debug app completed"
