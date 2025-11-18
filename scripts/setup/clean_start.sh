#!/bin/bash

set -euo pipefail

# Defaults (can be overridden via env or CLI flags)
SDK_ROOT_DEFAULT="${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}"
SDK_ROOT="$SDK_ROOT_DEFAULT"
AVD_NAME="${AVD_NAME:-Small_Phone}"
EMULATOR_FLAGS="${EMULATOR_FLAGS:-"-gpu swiftshader_indirect -accel on -no-snapshot-load"}"
ADB_BIN="${ADB_BIN:-}"
EMULATOR_BIN="${EMULATOR_BIN:-}"

usage() {
    cat <<EOF
Usage: $0 [OPTIONS]

Clean up local Android/Flutter processes and start a fresh emulator session.

Options:
  --sdk PATH           Override Android SDK root (default: $SDK_ROOT_DEFAULT)
  --avd NAME           Emulator AVD name (default: $AVD_NAME)
  --flags "ARGS"       Extra flags passed to emulator executable
  --adb PATH           Explicit path to adb binary
  --emulator PATH      Explicit path to emulator binary
  --help               Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --sdk)
            SDK_ROOT="$2"
            shift 2
            ;;
        --avd)
            AVD_NAME="$2"
            shift 2
            ;;
        --flags)
            EMULATOR_FLAGS="$2"
            shift 2
            ;;
        --adb)
            ADB_BIN="$2"
            shift 2
            ;;
        --emulator)
            EMULATOR_BIN="$2"
            shift 2
            ;;
        --help|-h)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            usage
            exit 1
            ;;
    esac
done

detect_binary() {
    local provided_path="$1"
    local fallback_name="$2"
    local fallback_path="$3"

    if [[ -n "$provided_path" ]]; then
        echo "$provided_path"
    elif [[ -x "$fallback_path" ]]; then
        echo "$fallback_path"
    elif command -v "$fallback_name" >/dev/null 2>&1; then
        command -v "$fallback_name"
    else
        echo ""
    fi
}

ADB_BIN=$(detect_binary "$ADB_BIN" adb "${SDK_ROOT}/platform-tools/adb")
EMULATOR_BIN=$(detect_binary "$EMULATOR_BIN" emulator "${SDK_ROOT}/emulator/emulator")

if [[ -z "$ADB_BIN" || ! -x "$ADB_BIN" ]]; then
    echo "Unable to locate adb binary. Set ANDROID_SDK_ROOT or use --adb."
    exit 1
fi

if [[ -z "$EMULATOR_BIN" || ! -x "$EMULATOR_BIN" ]]; then
    echo "Unable to locate emulator binary. Set ANDROID_SDK_ROOT or use --emulator."
    exit 1
fi

log() {
    printf '>> %s\n' "$*"
}

log "Cleaning up running processes..."
patterns=("python.*manage.py" "python3.*http.server" "flutter" "emulator" "qemu")
for pattern in "${patterns[@]}"; do
    pkill -f "$pattern" >/dev/null 2>&1 || true
done

log "Resetting adb (${ADB_BIN})..."
"$ADB_BIN" kill-server >/dev/null 2>&1 || true
sleep 2
"$ADB_BIN" start-server >/dev/null 2>&1

log "Waiting for environment to settle..."
sleep 3

log "Cleanup complete."
log "Starting emulator '${AVD_NAME}'..."
log "Command: $EMULATOR_BIN -avd ${AVD_NAME} ${EMULATOR_FLAGS}"

exec "$EMULATOR_BIN" -avd "${AVD_NAME}" ${EMULATOR_FLAGS}
