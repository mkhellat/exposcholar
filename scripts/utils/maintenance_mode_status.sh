#!/bin/bash

# Maintenance Mode Status Script
# Checks the current status of maintenance mode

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
VERBOSE="${VERBOSE:-false}"

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --verbose|-v)
            VERBOSE="true"
            shift
            ;;
        --maintenance-dir)
            MAINTENANCE_DIR="$2"
            MAINTENANCE_FLAG="${MAINTENANCE_DIR}/maintenance.enabled"
            shift 2
            ;;
        --help)
            echo "Usage: $0 [OPTIONS]"
            echo ""
            echo "Check maintenance mode status for ExpoScholar"
            echo ""
            echo "Options:"
            echo "  --verbose, -v          Show detailed information"
            echo "  --maintenance-dir DIR  Override maintenance directory path"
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

echo -e "${BLUE}🔍 Checking maintenance mode status...${NC}"
echo ""

# Check if maintenance directory exists
if [ ! -d "$MAINTENANCE_DIR" ]; then
    echo -e "${YELLOW}⚠️  Maintenance directory not found: $MAINTENANCE_DIR${NC}"
    echo -e "${BLUE}   Status: ${GREEN}DISABLED${NC} (directory doesn't exist)"
    exit 0
fi

# Check if flag file exists
if [ -f "$MAINTENANCE_FLAG" ]; then
    STATUS="${RED}ENABLED${NC}"
    STATUS_ICON="🔴"
else
    STATUS="${GREEN}DISABLED${NC}"
    STATUS_ICON="🟢"
fi

echo -e "${BLUE}📋 Maintenance Mode Status:${NC}"
echo -e "   Status: ${STATUS_ICON} ${STATUS}"
echo -e "   Directory: ${MAINTENANCE_DIR}"
echo -e "   Flag file: ${MAINTENANCE_FLAG}"

# Show flag file details if exists
if [ -f "$MAINTENANCE_FLAG" ]; then
    if command -v stat &> /dev/null; then
        MODIFIED_TIME=$(stat -c %y "$MAINTENANCE_FLAG" 2>/dev/null || stat -f "%Sm" "$MAINTENANCE_FLAG" 2>/dev/null || echo "unknown")
        echo -e "   Enabled since: ${MODIFIED_TIME}"
    fi
fi

# Verbose information
if [ "$VERBOSE" = "true" ]; then
    echo ""
    echo -e "${BLUE}📁 Directory Contents:${NC}"
    if [ -d "$MAINTENANCE_DIR" ]; then
        ls -lah "$MAINTENANCE_DIR" | tail -n +2 | while read -r line; do
            echo "   $line"
        done || echo "   (directory empty or inaccessible)"
    else
        echo "   (directory doesn't exist)"
    fi
    
    # Check for maintenance page
    MAINTENANCE_HTML="${MAINTENANCE_DIR}/index.html"
    if [ -f "$MAINTENANCE_HTML" ]; then
        HTML_SIZE=$(du -h "$MAINTENANCE_HTML" | cut -f1)
        echo -e "${GREEN}✅ Maintenance page found: $HTML_SIZE${NC}"
    else
        echo -e "${YELLOW}⚠️  Maintenance page not found: $MAINTENANCE_HTML${NC}"
    fi
    
    # Check for whitelist file
    WHITELIST_FILE="${MAINTENANCE_DIR}/whitelist.conf"
    if [ -f "$WHITELIST_FILE" ]; then
        WHITELIST_COUNT=$(grep -v '^#' "$WHITELIST_FILE" | grep -v '^$' | wc -l | tr -d ' ')
        echo -e "${BLUE}📝 Whitelist file found: $WHITELIST_COUNT IPs configured${NC}"
    else
        echo -e "${YELLOW}⚠️  Whitelist file not found: $WHITELIST_FILE${NC}"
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
    
    # Check maintenance log if exists
    LOG_FILE="${MAINTENANCE_DIR}/maintenance.log"
    if [ -f "$LOG_FILE" ]; then
        echo ""
        echo -e "${BLUE}📜 Recent Maintenance Log (last 5 entries):${NC}"
        tail -n 5 "$LOG_FILE" | while read -r line; do
            echo "   $line"
        done
    fi
fi

# Test maintenance status endpoint if available
if [ "$VERBOSE" = "true" ] && command -v curl &> /dev/null; then
    echo ""
    echo -e "${BLUE}🌐 Testing Maintenance Status Endpoint:${NC}"
    if curl -s http://localhost/maintenance-status 2>/dev/null; then
        echo ""
    else
        echo -e "${YELLOW}⚠️  Could not reach maintenance-status endpoint${NC}"
        echo -e "${YELLOW}   (This is normal if not running locally or nginx not configured)${NC}"
    fi
fi

echo ""
echo -e "${BLUE}💡 Quick Actions:${NC}"
if [ -f "$MAINTENANCE_FLAG" ]; then
    echo -e "   Disable: ${GREEN}./scripts/utils/maintenance_mode_disable.sh${NC}"
else
    echo -e "   Enable:  ${YELLOW}./scripts/utils/maintenance_mode_enable.sh${NC}"
fi
echo -e "   Whitelist: ${BLUE}./scripts/utils/maintenance_mode_whitelist.sh list${NC}"

