#!/bin/bash
# Script to create a dummy video file for testing

set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

info() { echo -e "${GREEN}[INFO]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; }

usage() {
    cat <<EOF
Usage: $0 [OPTIONS]

Options:
  --duration SECONDS     Video duration (default: 10)
  --output PATH          Output file path (default: ./dummy_video.mp4)
  --resolution WxH       Resolution (default: 1280x720)
  --fps FPS              Frames per second (default: 30)
  --frequency HZ         Audio tone frequency (default: 1000)
  --help                 Show this help message
EOF
}

DURATION=10
OUTPUT_PATH="./dummy_video.mp4"
RESOLUTION="1280x720"
FPS=30
FREQUENCY=1000

while [[ $# -gt 0 ]]; do
    case "$1" in
        --duration)
            DURATION="$2"; shift 2 ;;
        --output)
            OUTPUT_PATH="$2"; shift 2 ;;
        --resolution)
            RESOLUTION="$2"; shift 2 ;;
        --fps)
            FPS="$2"; shift 2 ;;
        --frequency)
            FREQUENCY="$2"; shift 2 ;;
        --help|-h)
            usage; exit 0 ;;
        *)
            warn "Unknown option: $1"
            usage; exit 1 ;;
    esac
done

if ! command -v ffmpeg >/dev/null 2>&1; then
    error "ffmpeg is not installed. Install it via your package manager."
    exit 1
fi

info "Creating dummy video"
info "Duration: ${DURATION}s"
info "Resolution: ${RESOLUTION}"
info "FPS: ${FPS}"
info "Audio frequency: ${FREQUENCY}Hz"
info "Output: $OUTPUT_PATH"

ffmpeg -loglevel warning \
    -f lavfi -i "testsrc=duration=${DURATION}:size=${RESOLUTION}:rate=${FPS}" \
    -f lavfi -i "sine=frequency=${FREQUENCY}:duration=${DURATION}" \
    -c:v libx264 -preset fast -crf 22 \
    -c:a aac -b:a 192k \
    -pix_fmt yuv420p \
    -y "$OUTPUT_PATH"

if [[ -f "$OUTPUT_PATH" ]]; then
    FILE_SIZE=$(stat -f%z "$OUTPUT_PATH" 2>/dev/null || stat -c%s "$OUTPUT_PATH" 2>/dev/null || echo "unknown")
    info "Dummy video created successfully ($FILE_SIZE bytes)"
    info "To push to an emulator: ./scripts/utils/push_to_vm.sh $OUTPUT_PATH"
else
    error "Failed to create video file"
    exit 1
fi
