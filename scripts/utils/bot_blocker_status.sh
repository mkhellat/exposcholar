#!/bin/bash

# Bot Blocker Status Script
# Checks the current status of bot blocker and honeypot protection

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
BOT_BLOCKER_FLAG="${BOT_BLOCKER_FLAG:-/opt/exposcholar/bot-blocker.enabled}"
BOT_BLOCKER_DIR="${BOT_BLOCKER_DIR:-$(dirname "$BOT_BLOCKER_FLAG")}"
VERBOSE="${VERBOSE:-false}"

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --verbose|-v)
            VERBOSE="true"
            shift
            ;;
        --bot-blocker-dir)
            BOT_BLOCKER_DIR="$2"
            BOT_BLOCKER_FLAG="${BOT_BLOCKER_DIR}/bot-blocker.enabled"
            shift 2
            ;;
        --help)
            echo "Usage: $0 [OPTIONS]"
            echo ""
            echo "Check bot blocker and honeypot protection status for ExpoScholar"
            echo ""
            echo "Options:"
            echo "  --verbose, -v          Show detailed information"
            echo "  --bot-blocker-dir DIR Override bot blocker directory path"
            echo "  --help                 Show this help message"
            echo ""
            exit 0
            ;;
        *)
            echo -e "${RED}❌ Unknown option: $1${NC}"
            echo "Use --help for usage information"
            exit 1
            ;;
    esac
done

echo -e "${BLUE}🛡️  Checking bot blocker and honeypot protection status...${NC}"
echo ""

# Check if flag file exists
if [ -f "$BOT_BLOCKER_FLAG" ]; then
    STATUS="${GREEN}ENABLED${NC}"
    STATUS_ICON="🟢"
else
    STATUS="${RED}DISABLED${NC}"
    STATUS_ICON="🔴"
fi

echo -e "${BLUE}📋 Bot Blocker Status:${NC}"
echo -e "   Status: ${STATUS_ICON} ${STATUS}"
echo -e "   Directory: ${BOT_BLOCKER_DIR}"
echo -e "   Flag file: ${BOT_BLOCKER_FLAG}"

# Show flag file details if exists
if [ -f "$BOT_BLOCKER_FLAG" ]; then
    if command -v stat &> /dev/null; then
        MODIFIED_TIME=$(stat -c %y "$BOT_BLOCKER_FLAG" 2>/dev/null || stat -f "%Sm" "$BOT_BLOCKER_FLAG" 2>/dev/null || echo "unknown")
        echo -e "   Enabled since: ${MODIFIED_TIME}"
    fi
fi

# Verbose information
if [ "$VERBOSE" = "true" ]; then
    echo ""
    echo -e "${BLUE}📁 Bot Blocker Configuration:${NC}"
    
    # Check for bot blocker config files
    CONFIG_DIR="${PROJECT_ROOT}/infrastructure/security/bot-blocker"
    if [ -d "$CONFIG_DIR" ]; then
        echo -e "${GREEN}✅ Bot blocker configuration directory found${NC}"
        echo "   Location: $CONFIG_DIR"
        echo ""
        echo "   Configuration files:"
        for file in bots.conf referrers.conf scanners.conf whitelist.conf blacklist.conf; do
            if [ -f "${CONFIG_DIR}/${file}" ]; then
                SIZE=$(du -h "${CONFIG_DIR}/${file}" | cut -f1)
                echo -e "     ${GREEN}✓${NC} $file ($SIZE)"
            else
                echo -e "     ${YELLOW}⚠${NC}  $file (not found)"
            fi
        done
    else
        echo -e "${YELLOW}⚠️  Bot blocker configuration directory not found${NC}"
        echo "   Location: $CONFIG_DIR"
    fi
    
    # Check for honeypot config
    HONEYPOT_DIR="${PROJECT_ROOT}/infrastructure/security/honeypot"
    if [ -d "$HONEYPOT_DIR" ]; then
        echo ""
        echo -e "${BLUE}🍯 Honeypot Configuration:${NC}"
        if [ -f "${HONEYPOT_DIR}/honeypot.conf" ]; then
            SIZE=$(du -h "${HONEYPOT_DIR}/honeypot.conf" | cut -f1)
            echo -e "${GREEN}✅ Honeypot configuration found: $SIZE${NC}"
        else
            echo -e "${YELLOW}⚠️  Honeypot configuration not found${NC}"
        fi
    fi
    
    # Check nginx configuration
    if command -v nginx &> /dev/null; then
        echo ""
        echo -e "${BLUE}🔍 Nginx Configuration:${NC}"
        if sudo nginx -t 2>/dev/null || nginx -t 2>/dev/null; then
            echo -e "${GREEN}✅ Nginx configuration is valid${NC}"
        else
            echo -e "${RED}❌ Nginx configuration has errors${NC}"
        fi
    fi
    
    # Check honeypot log if exists
    HONEYPOT_LOG="/var/log/nginx/honeypot.log"
    if [ -f "$HONEYPOT_LOG" ]; then
        echo ""
        echo -e "${BLUE}📜 Recent Honeypot Log (last 5 entries):${NC}"
        tail -n 5 "$HONEYPOT_LOG" 2>/dev/null | while read -r line; do
            echo "   $line"
        done || echo -e "${YELLOW}   (log file not readable or empty)${NC}"
        
        if [ -f "$HONEYPOT_LOG" ]; then
            LOG_SIZE=$(du -h "$HONEYPOT_LOG" | cut -f1)
            LOG_LINES=$(wc -l < "$HONEYPOT_LOG" 2>/dev/null || echo "0")
            echo ""
            echo -e "${BLUE}   Log statistics:${NC}"
            echo "     Size: $LOG_SIZE"
            echo "     Lines: $LOG_LINES"
        fi
    else
        echo ""
        echo -e "${YELLOW}⚠️  Honeypot log file not found: $HONEYPOT_LOG${NC}"
        echo -e "${YELLOW}   (This is normal if no honeypot hits yet)${NC}"
    fi
    
    # Check bot blocker log if exists
    BOT_BLOCKER_LOG="${BOT_BLOCKER_DIR}/bot-blocker.log"
    if [ -f "$BOT_BLOCKER_LOG" ]; then
        echo ""
        echo -e "${BLUE}📜 Bot Blocker Log (last 5 entries):${NC}"
        tail -n 5 "$BOT_BLOCKER_LOG" | while read -r line; do
            echo "   $line"
        done
    fi
fi

echo ""
echo -e "${BLUE}💡 Quick Actions:${NC}"
if [ -f "$BOT_BLOCKER_FLAG" ]; then
    echo -e "   Disable: ${RED}./scripts/utils/bot_blocker_disable.sh${NC}"
else
    echo -e "   Enable:  ${GREEN}./scripts/utils/bot_blocker_enable.sh${NC}"
fi
echo -e "   Monitor: ${BLUE}tail -f /var/log/nginx/honeypot.log${NC}"

