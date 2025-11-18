#!/bin/bash

# Enable Bot Blocker Script
# Enables bot blocker and honeypot protection in NGINX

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
NGINX_CONFIG_TEST="${NGINX_CONFIG_TEST:-true}"
NGINX_RELOAD="${NGINX_RELOAD:-false}"

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --reload-nginx)
            NGINX_RELOAD="true"
            shift
            ;;
        --no-nginx-test)
            NGINX_CONFIG_TEST="false"
            shift
            ;;
        --help)
            echo "Usage: $0 [OPTIONS]"
            echo ""
            echo "Enable bot blocker and honeypot protection for ExpoScholar"
            echo ""
            echo "Options:"
            echo "  --reload-nginx          Automatically reload nginx after enabling"
            echo "  --no-nginx-test         Skip nginx configuration test"
            echo "  --help                  Show this help message"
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

echo -e "${BLUE}🛡️  Enabling bot blocker and honeypot protection...${NC}"

# Check if running as root (may be needed for production)
if [ "$EUID" -ne 0 ] && [ "${BOT_BLOCKER_FLAG}" = "/opt/exposcholar/bot-blocker.enabled" ]; then
    echo -e "${YELLOW}⚠️  Warning: Not running as root. May need sudo for production directory.${NC}"
fi

# Check if bot blocker is already enabled
if [ -f "$BOT_BLOCKER_FLAG" ]; then
    echo -e "${YELLOW}⚠️  Bot blocker is already enabled${NC}"
    echo -e "${BLUE}   Flag file: $BOT_BLOCKER_FLAG${NC}"
    exit 0
fi

# Create the flag file
echo -e "${BLUE}📝 Creating bot blocker flag file...${NC}"
touch "$BOT_BLOCKER_FLAG" || {
    echo -e "${RED}❌ Failed to create bot blocker flag file${NC}"
    echo -e "${RED}   Location: $BOT_BLOCKER_FLAG${NC}"
    exit 1
}

# Log the action
BOT_BLOCKER_DIR="$(dirname "$BOT_BLOCKER_FLAG")"
if [ -d "$BOT_BLOCKER_DIR" ]; then
    echo "$(date -Iseconds): ENABLED by $(whoami) from $(hostname)" >> "${BOT_BLOCKER_DIR}/bot-blocker.log" 2>/dev/null || true
fi

# Test nginx configuration if requested
if [ "$NGINX_CONFIG_TEST" = "true" ]; then
    if command -v nginx &> /dev/null; then
        echo -e "${BLUE}🔍 Testing nginx configuration...${NC}"
        if sudo nginx -t 2>/dev/null || nginx -t 2>/dev/null; then
            echo -e "${GREEN}✅ Nginx configuration is valid${NC}"
        else
            echo -e "${YELLOW}⚠️  Nginx configuration test failed (may need to update config)${NC}"
            echo -e "${YELLOW}   Bot blocker is enabled, but nginx may not be configured correctly${NC}"
        fi
    else
        echo -e "${YELLOW}⚠️  nginx command not found, skipping configuration test${NC}"
    fi
fi

# Reload nginx if requested
if [ "$NGINX_RELOAD" = "true" ]; then
    echo -e "${BLUE}🔄 Reloading nginx...${NC}"
    if sudo systemctl reload nginx 2>/dev/null || systemctl reload nginx 2>/dev/null; then
        echo -e "${GREEN}✅ Nginx reloaded successfully${NC}"
    elif sudo service nginx reload 2>/dev/null || service nginx reload 2>/dev/null; then
        echo -e "${GREEN}✅ Nginx reloaded successfully${NC}"
    else
        echo -e "${YELLOW}⚠️  Failed to reload nginx automatically${NC}"
        echo -e "${YELLOW}   Please reload nginx manually: sudo systemctl reload nginx${NC}"
    fi
fi

echo -e "${GREEN}✅ Bot blocker and honeypot protection enabled successfully!${NC}"
echo ""
echo -e "${BLUE}📋 Summary:${NC}"
echo -e "   Flag file: ${BOT_BLOCKER_FLAG}"
echo -e "   Status: ${GREEN}ENABLED${NC}"
echo ""
echo -e "${BLUE}💡 Next steps:${NC}"
echo -e "   1. Verify bot blocker is working: curl -A 'BadBot/1.0' http://localhost/"
echo -e "   2. Check status: ./scripts/utils/bot_blocker_status.sh"
echo -e "   3. Monitor logs: tail -f /var/log/nginx/honeypot.log"
if [ "$NGINX_RELOAD" != "true" ]; then
    echo -e "   4. Reload nginx to activate: sudo systemctl reload nginx"
fi

