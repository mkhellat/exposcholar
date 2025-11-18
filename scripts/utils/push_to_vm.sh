#!/bin/bash
# Script to push files to an Android VM/device via ADB

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

info() { echo -e "${GREEN}[INFO]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; }

usage() {
    cat <<EOF
Usage: $0 [OPTIONS] <file_path>

Options:
  --dest PATH       Destination path in device (default: /sdcard/Download/<file>)
  --host HOST       ADB host (default: localhost)
  --port PORT       ADB port (default: 5555)
  --adb PATH        adb binary (default: detected from PATH)
  --help            Show this help message
EOF
}

ADB_HOST="${ADB_HOST:-localhost}"
ADB_PORT="${ADB_PORT:-5555}"
ADB_BIN="${ADB_BIN:-$(command -v adb || true)}"
DEST_PATH=""

ARGS=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        --dest)
            DEST_PATH="$2"; shift 2 ;;
        --host)
            ADB_HOST="$2"; shift 2 ;;
        --port)
            ADB_PORT="$2"; shift 2 ;;
        --adb)
            ADB_BIN="$2"; shift 2 ;;
        --help|-h)
            usage; exit 0 ;;
        --)
            shift; ARGS+=("$@"); break ;;
        *)
            ARGS+=("$1"); shift ;;
    esac
done

if [[ ${#ARGS[@]} -lt 1 ]]; then
    usage
    exit 1
fi

if [[ -z "$ADB_BIN" || ! -x "$ADB_BIN" ]]; then
    error "adb binary not found. Install Android platform-tools or set --adb."
    exit 1
fi

FILE_PATH="${ARGS[0]}"
if [[ ! -f "$FILE_PATH" ]]; then
    error "File not found: $FILE_PATH"
    exit 1
fi

if [[ -z "$DEST_PATH" ]]; then
    DEST_PATH="/sdcard/Download/$(basename "$FILE_PATH")"
fi

info "Source: $FILE_PATH"
info "Destination: $DEST_PATH"
info "ADB target: ${ADB_HOST}:${ADB_PORT}"

DEVICE_ID="${ADB_HOST}:${ADB_PORT}"

if ! "$ADB_BIN" devices | grep -q "${DEVICE_ID}.*device"; then
    info "Connecting to ${DEVICE_ID}..."
    "$ADB_BIN" connect "${DEVICE_ID}" >/dev/null 2>&1 || true
    sleep 2
fi

if ! "$ADB_BIN" devices | grep -q "${DEVICE_ID}.*device"; then
    error "Failed to connect to ${DEVICE_ID}. Ensure emulator/device is running."
    exit 1
fi

info "Transferring file..."
"$ADB_BIN" -s "${DEVICE_ID}" push "$FILE_PATH" "$DEST_PATH"
info "File transferred successfully."

FILE_SIZE=$(stat -f%z "$FILE_PATH" 2>/dev/null || stat -c%s "$FILE_PATH" 2>/dev/null || echo "unknown")
info "Local file size: $FILE_SIZE bytes"

VM_SIZE=$("$ADB_BIN" -s "${DEVICE_ID}" shell "stat -c%s '$DEST_PATH' 2>/dev/null" || echo "0")
if [[ "$VM_SIZE" != "0" ]]; then
    info "Remote file size: $VM_SIZE bytes"
fi

info "To use in Flutter, reference path: $DEST_PATH"

