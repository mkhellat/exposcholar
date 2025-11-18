#!/bin/bash

# Disable Maintenance Mode Script
# Removes the maintenance.enabled flag file to deactivate maintenance mode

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

# Default paths (production)
MAINTENANCE_DIR="${MAINTENANCE_DIR:-/opt/exposcholar/maintenance}"
MAINTENANCE_FLAG="${MAINTENANCE_DIR}/maintenance.enabled"
NGINX_CONFIG_TEST="${NGINX_CONFIG_TEST:-true}"
NGINX_RELOAD="${NGINX_RELOAD:-false}"

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --reload-nginx)
            NGINX_RELOAD="true"
            shift
            ;;
        --maintenance-dir)
            MAINTENANCE_DIR="$2"
            MAINTENANCE_FLAG="${MAINTENANCE_DIR}/maintenance.enabled"
            shift 2
            ;;
        --no-nginx-test)
            NGINX_CONFIG_TEST="false"
            shift
            ;;
        --help)
            echo "Usage: $0 [OPTIONS]"
            echo ""
            echo "Disable maintenance mode for ExpoScholar"
            echo ""
            echo "Options:"
            echo "  --reload-nginx          Automatically reload nginx after disabling"
            echo "  --maintenance-dir DIR   Override maintenance directory path"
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

echo -e "${BLUE}🔧 Disabling maintenance mode for ExpoScholar...${NC}"

# Check if running as root (may be needed for production)
if [ "$EUID" -ne 0 ] && [ "${MAINTENANCE_DIR}" = "/opt/exposcholar/maintenance" ]; then
    echo -e "${YELLOW}⚠️  Warning: Not running as root. May need sudo for production directory.${NC}"
fi

# Check if maintenance mode is enabled
if [ ! -f "$MAINTENANCE_FLAG" ]; then
    echo -e "${YELLOW}⚠️  Maintenance mode is already disabled${NC}"
    echo -e "${BLUE}   Flag file not found: $MAINTENANCE_FLAG${NC}"
    exit 0
fi

# Remove the flag file
echo -e "${BLUE}📝 Removing maintenance mode flag file...${NC}"
rm -f "$MAINTENANCE_FLAG" || {
    echo -e "${RED}❌ Failed to remove maintenance mode flag file${NC}"
    echo -e "${RED}   Location: $MAINTENANCE_FLAG${NC}"
    exit 1
}

# Verify removal
if [ -f "$MAINTENANCE_FLAG" ]; then
    echo -e "${RED}❌ Failed to remove flag file (may require sudo)${NC}"
    exit 1
fi

# Log the action
echo "$(date -Iseconds): DISABLED by $(whoami) from $(hostname)" >> "${MAINTENANCE_DIR}/maintenance.log" 2>/dev/null || true

# Test nginx configuration if requested
if [ "$NGINX_CONFIG_TEST" = "true" ]; then
    if command -v nginx &> /dev/null; then
        echo -e "${BLUE}🔍 Testing nginx configuration...${NC}"
        if sudo nginx -t 2>/dev/null || nginx -t 2>/dev/null; then
            echo -e "${GREEN}✅ Nginx configuration is valid${NC}"
        else
            echo -e "${YELLOW}⚠️  Nginx configuration test failed${NC}"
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

echo -e "${GREEN}✅ Maintenance mode disabled successfully!${NC}"
echo ""
echo -e "${BLUE}📋 Summary:${NC}"
echo -e "   Flag file: ${MAINTENANCE_FLAG} (removed)"
echo -e "   Status: ${GREEN}DISABLED${NC}"
echo ""
echo -e "${BLUE}💡 Next steps:${NC}"
echo -e "   1. Verify site is accessible: curl -I http://localhost/"
echo -e "   2. Check status: ./scripts/utils/maintenance_mode_status.sh"
if [ "$NGINX_RELOAD" != "true" ]; then
    echo -e "   3. Reload nginx to apply changes: sudo systemctl reload nginx"
fi

