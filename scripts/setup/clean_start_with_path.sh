#!/bin/bash

set -euo pipefail

usage() {
    cat <<EOF
Usage: $0 [OPTIONS] [-- clean-start-flags]

Wrapper around clean_start.sh that ensures ANDROID_SDK_ROOT and PATH are
configured before delegating to the main script.

Options:
  --sdk PATH   Android SDK root (default: \$ANDROID_SDK_ROOT or \$HOME/Android/Sdk)
  --help       Show this help message

Any arguments after "--" are passed directly to clean_start.sh.
EOF
}

SDK_ROOT="${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}"
extra_args=()

while [[ $# -gt 0 ]]; do
    case "$1" in
        --sdk)
            SDK_ROOT="$2"
            shift 2
            ;;
        --help|-h)
            usage
            exit 0
            ;;
        --)
            shift
            extra_args+=("$@")
            break
            ;;
        *)
            extra_args+=("$1")
            shift
            ;;
    esac
done

export ANDROID_SDK_ROOT="$SDK_ROOT"
export PATH="$ANDROID_SDK_ROOT/emulator:$ANDROID_SDK_ROOT/platform-tools:$PATH"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec "$SCRIPT_DIR/clean_start.sh" "${extra_args[@]}"
