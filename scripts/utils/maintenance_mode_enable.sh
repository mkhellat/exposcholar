#!/bin/bash

# Enable Maintenance Mode Script
# Creates the maintenance.enabled flag file to activate maintenance mode in Nginx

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
MAINTENANCE_MESSAGE="${MAINTENANCE_MESSAGE:-}"

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --reload-nginx)
            NGINX_RELOAD="true"
            shift
            ;;
        --message)
            MAINTENANCE_MESSAGE="$2"
            shift 2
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
            echo "Enable maintenance mode for ExpoScholar"
            echo ""
            echo "Options:"
            echo "  --reload-nginx          Automatically reload nginx after enabling"
            echo "  --message \"TEXT\"       Optional message to log (for documentation)"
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

echo -e "${BLUE}🔧 Enabling maintenance mode for ExpoScholar...${NC}"

# Check if running as root (may be needed for production)
if [ "$EUID" -ne 0 ] && [ "${MAINTENANCE_DIR}" = "/opt/exposcholar/maintenance" ]; then
    echo -e "${YELLOW}⚠️  Warning: Not running as root. May need sudo for production directory.${NC}"
fi

# Create maintenance directory if it doesn't exist
if [ ! -d "$MAINTENANCE_DIR" ]; then
    echo -e "${YELLOW}📁 Creating maintenance directory: $MAINTENANCE_DIR${NC}"
    mkdir -p "$MAINTENANCE_DIR" || {
        echo -e "${RED}❌ Failed to create maintenance directory${NC}"
        exit 1
    }
    
    # Copy maintenance page if it doesn't exist
    MAINTENANCE_HTML="${MAINTENANCE_DIR}/index.html"
    if [ ! -f "$MAINTENANCE_HTML" ]; then
        if [ -f "${PROJECT_ROOT}/infrastructure/maintenance/index.html" ]; then
            echo -e "${YELLOW}📄 Copying maintenance page template...${NC}"
            cp "${PROJECT_ROOT}/infrastructure/maintenance/index.html" "$MAINTENANCE_HTML"
        else
            echo -e "${YELLOW}⚠️  Maintenance page template not found at ${PROJECT_ROOT}/infrastructure/maintenance/index.html${NC}"
            echo -e "${YELLOW}   You may need to create it manually${NC}"
        fi
    fi
fi

# Check if maintenance mode is already enabled
if [ -f "$MAINTENANCE_FLAG" ]; then
    echo -e "${YELLOW}⚠️  Maintenance mode is already enabled${NC}"
    echo -e "${BLUE}   Flag file: $MAINTENANCE_FLAG${NC}"
    if [ -n "$MAINTENANCE_MESSAGE" ]; then
        echo "$(date -Iseconds): $MAINTENANCE_MESSAGE" >> "${MAINTENANCE_DIR}/maintenance.log" 2>/dev/null || true
    fi
    exit 0
fi

# Create the flag file
echo -e "${BLUE}📝 Creating maintenance mode flag file...${NC}"
touch "$MAINTENANCE_FLAG" || {
    echo -e "${RED}❌ Failed to create maintenance mode flag file${NC}"
    echo -e "${RED}   Location: $MAINTENANCE_FLAG${NC}"
    exit 1
}

# Log the action
if [ -n "$MAINTENANCE_MESSAGE" ]; then
    echo "$(date -Iseconds): ENABLED - $MAINTENANCE_MESSAGE" >> "${MAINTENANCE_DIR}/maintenance.log" 2>/dev/null || true
else
    echo "$(date -Iseconds): ENABLED by $(whoami) from $(hostname)" >> "${MAINTENANCE_DIR}/maintenance.log" 2>/dev/null || true
fi

# Test nginx configuration if requested
if [ "$NGINX_CONFIG_TEST" = "true" ]; then
    if command -v nginx &> /dev/null; then
        echo -e "${BLUE}🔍 Testing nginx configuration...${NC}"
        if sudo nginx -t 2>/dev/null || nginx -t 2>/dev/null; then
            echo -e "${GREEN}✅ Nginx configuration is valid${NC}"
        else
            echo -e "${YELLOW}⚠️  Nginx configuration test failed (may need to update config)${NC}"
            echo -e "${YELLOW}   Maintenance mode is enabled, but nginx may not be configured correctly${NC}"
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

echo -e "${GREEN}✅ Maintenance mode enabled successfully!${NC}"
echo ""
echo -e "${BLUE}📋 Summary:${NC}"
echo -e "   Flag file: ${MAINTENANCE_FLAG}"
echo -e "   Status: ${GREEN}ENABLED${NC}"
echo ""
echo -e "${BLUE}💡 Next steps:${NC}"
echo -e "   1. Verify maintenance page is shown: curl -I http://localhost/"
echo -e "   2. Check status: ./scripts/utils/maintenance_mode_status.sh"
echo -e "   3. Disable when done: ./scripts/utils/maintenance_mode_disable.sh"
if [ "$NGINX_RELOAD" != "true" ]; then
    echo -e "   4. Reload nginx to activate: sudo systemctl reload nginx"
fi

