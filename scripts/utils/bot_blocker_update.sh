#!/bin/bash

# Bot Blocker Update Script
# Updates bot blocker configuration files
# Can fetch latest lists or update local configurations

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../../.." && pwd)"

# Default paths
BOT_BLOCKER_DIR="${PROJECT_ROOT}/infrastructure/security/bot-blocker"
BACKUP_DIR="${BACKUP_DIR:-${BOT_BLOCKER_DIR}/backups}"
UPDATE_SOURCE="${UPDATE_SOURCE:-local}"

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --source)
            UPDATE_SOURCE="$2"
            shift 2
            ;;
        --bot-blocker-dir)
            BOT_BLOCKER_DIR="$2"
            shift 2
            ;;
        --backup-dir)
            BACKUP_DIR="$2"
            shift 2
            ;;
        --help)
            echo "Usage: $0 [OPTIONS]"
            echo ""
            echo "Update bot blocker configuration files"
            echo ""
            echo "Options:"
            echo "  --source SOURCE         Update source: 'local' (default) or 'remote'"
            echo "  --bot-blocker-dir DIR  Override bot blocker directory path"
            echo "  --backup-dir DIR       Directory for backups"
            echo "  --help                 Show this help message"
            echo ""
            echo "Note: Currently supports local updates only."
            echo "      Remote updates from upstream sources can be added later."
            exit 0
            ;;
        *)
            echo -e "${RED}❌ Unknown option: $1${NC}"
            echo "Use --help for usage information"
            exit 1
            ;;
    esac
done

echo -e "${BLUE}🔄 Updating bot blocker configuration...${NC}"

# Check if bot blocker directory exists
if [ ! -d "$BOT_BLOCKER_DIR" ]; then
    echo -e "${RED}❌ Bot blocker directory not found: $BOT_BLOCKER_DIR${NC}"
    exit 1
fi

# Create backup directory
mkdir -p "$BACKUP_DIR" || {
    echo -e "${RED}❌ Failed to create backup directory${NC}"
    exit 1
}

# Create backup with timestamp
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_PATH="${BACKUP_DIR}/bot-blocker-${TIMESTAMP}"

echo -e "${BLUE}📦 Creating backup...${NC}"
mkdir -p "$BACKUP_PATH"
cp -r "${BOT_BLOCKER_DIR}"/*.conf "$BACKUP_PATH"/ 2>/dev/null || {
    echo -e "${YELLOW}⚠️  No configuration files found to backup${NC}"
}

echo -e "${GREEN}✅ Backup created: $BACKUP_PATH${NC}"

# Currently only local updates are supported
# Remote updates can be added later if needed
if [ "$UPDATE_SOURCE" = "local" ]; then
    echo -e "${BLUE}📝 Local update mode${NC}"
    echo -e "${YELLOW}ℹ️  Bot blocker configurations are maintained locally${NC}"
    echo -e "${YELLOW}   To update bot patterns, edit files in: $BOT_BLOCKER_DIR${NC}"
    echo ""
    echo -e "${BLUE}📋 Current configuration files:${NC}"
    for file in bots.conf referrers.conf scanners.conf whitelist.conf blacklist.conf; do
        if [ -f "${BOT_BLOCKER_DIR}/${file}" ]; then
            SIZE=$(du -h "${BOT_BLOCKER_DIR}/${file}" | cut -f1)
            MODIFIED=$(stat -c %y "${BOT_BLOCKER_DIR}/${file}" 2>/dev/null || stat -f "%Sm" "${BOT_BLOCKER_DIR}/${file}" 2>/dev/null || echo "unknown")
            echo -e "   ${GREEN}✓${NC} $file ($SIZE, modified: $MODIFIED)"
        else
            echo -e "   ${YELLOW}⚠${NC}  $file (not found)"
        fi
    done
elif [ "$UPDATE_SOURCE" = "remote" ]; then
    echo -e "${YELLOW}⚠️  Remote updates not yet implemented${NC}"
    echo -e "${YELLOW}   This feature can be added to fetch from upstream sources${NC}"
    exit 1
else
    echo -e "${RED}❌ Unknown update source: $UPDATE_SOURCE${NC}"
    exit 1
fi

echo ""
echo -e "${GREEN}✅ Bot blocker update completed!${NC}"
echo ""
echo -e "${BLUE}💡 Next steps:${NC}"
echo -e "   1. Review updated configurations"
echo -e "   2. Test nginx config: sudo nginx -t"
echo -e "   3. Reload nginx: sudo systemctl reload nginx"
echo -e "   4. Check status: ./scripts/utils/bot_blocker_status.sh"

