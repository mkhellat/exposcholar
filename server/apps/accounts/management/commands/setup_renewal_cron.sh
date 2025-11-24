#!/bin/bash
#
# Subscription renewal cron job setup script
#    Copyright (C) 2025 ExpoScholar contributors
#
#    This program is free software; you can redistribute it and/or
#    modify it under the terms of the GNU General Public License as
#    published by the Free Software Foundation; either version 3, or
#    (at your option) any later version.
#
#    This program is distributed in the hope that it will be useful,
#    but WITHOUT ANY WARRANTY; without even the implied warranty of
#    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
#    General Public License for more details.
#
#    You should have received a copy of the GNU General Public License
#    along with this program; if not, write to the Free Software
#    Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
#    02111-1307, USA.
#
#    See also https://www.gnu.org/licenses/gpl.html
#
#    IMPORTANT: This software includes additional non-commercial use
#    restrictions. See the LICENSE file for complete terms.
#
# This script sets up automated subscription renewal processing

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$(dirname "$(dirname "$SCRIPT_DIR")")")"
SERVER_DIR="$PROJECT_DIR/server"

# Check if we're in the right directory
if [ ! -f "$SERVER_DIR/manage.py" ]; then
    echo -e "${RED}Error: manage.py not found in $SERVER_DIR${NC}"
    echo "Please run this script from the project root directory"
    exit 1
fi

# Get virtual environment path
VENV_PATH="$SERVER_DIR/.venv"
if [ ! -d "$VENV_PATH" ]; then
    echo -e "${RED}Error: Virtual environment not found at $VENV_PATH${NC}"
    echo "Please create a virtual environment first"
    exit 1
fi

# Get Python and manage.py paths
PYTHON_PATH="$VENV_PATH/bin/python"
MANAGE_PY="$SERVER_DIR/manage.py"

# Check if Python and manage.py exist
if [ ! -f "$PYTHON_PATH" ]; then
    echo -e "${RED}Error: Python not found at $PYTHON_PATH${NC}"
    exit 1
fi

if [ ! -f "$MANAGE_PY" ]; then
    echo -e "${RED}Error: manage.py not found at $MANAGE_PY${NC}"
    exit 1
fi

echo -e "${GREEN}Setting up subscription renewal cron job...${NC}"
echo "Project directory: $PROJECT_DIR"
echo "Server directory: $SERVER_DIR"
echo "Virtual environment: $VENV_PATH"
echo "Python path: $PYTHON_PATH"
echo "Manage.py path: $MANAGE_PY"

# Create log directory if it doesn't exist
LOG_DIR="/var/log/exposcholar"
if [ ! -d "$LOG_DIR" ]; then
    echo -e "${YELLOW}Creating log directory: $LOG_DIR${NC}"
    sudo mkdir -p "$LOG_DIR"
    sudo chown $(whoami):$(whoami) "$LOG_DIR"
fi

# Create the cron job entry
# Run daily at 3:00 AM to process renewals 7 days ahead
CRON_ENTRY="0 3 * * * cd $PROJECT_DIR && $PYTHON_PATH $MANAGE_PY process_subscription_renewals --days-ahead 7 >> $LOG_DIR/renewal_processing.log 2>&1"

echo -e "${YELLOW}Adding cron job entry:${NC}"
echo "$CRON_ENTRY"

# Add to crontab
(crontab -l 2>/dev/null; echo "$CRON_ENTRY") | crontab -

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Cron job added successfully${NC}"
else
    echo -e "${RED}✗ Failed to add cron job${NC}"
    exit 1
fi

# Test the management command
echo -e "${YELLOW}Testing the renewal management command...${NC}"
cd "$PROJECT_DIR"
$PYTHON_PATH $MANAGE_PY process_subscription_renewals --dry-run --days-ahead 7

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Management command test successful${NC}"
else
    echo -e "${RED}✗ Management command test failed${NC}"
    echo "Please check the command and try again"
    exit 1
fi

# Create a test script for manual testing
TEST_SCRIPT="$SERVER_DIR/test_renewal.sh"
cat > "$TEST_SCRIPT" << EOF
#!/bin/bash
# Test script for subscription renewal processing

echo "Testing subscription renewal processing..."
cd "$PROJECT_DIR"
$PYTHON_PATH $MANAGE_PY process_subscription_renewals --dry-run --days-ahead 7
EOF

chmod +x "$TEST_SCRIPT"
echo -e "${GREEN}✓ Test script created: $TEST_SCRIPT${NC}"

# Display current crontab
echo -e "${YELLOW}Current crontab entries:${NC}"
crontab -l | grep -E "(renewal|exposcholar)" || echo "No exposcholar cron jobs found"

# Display log file location
echo -e "${YELLOW}Log file location: $LOG_DIR/renewal_processing.log${NC}"

# Instructions
echo -e "${GREEN}Setup completed successfully!${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo "1. Monitor the log file: tail -f $LOG_DIR/renewal_processing.log"
echo "2. Test the renewal process: $TEST_SCRIPT"
echo "3. Check cron job status: crontab -l"
echo "4. Verify the cron job is running: ps aux | grep cron"
echo ""
echo -e "${YELLOW}Manual testing:${NC}"
echo "• Dry run: $PYTHON_PATH $MANAGE_PY process_subscription_renewals --dry-run"
echo "• Process renewals: $PYTHON_PATH $MANAGE_PY process_subscription_renewals"
echo "• Specific payment method: $PYTHON_PATH $MANAGE_PY process_subscription_renewals --payment-method stripe"
echo ""
echo -e "${YELLOW}Monitoring:${NC}"
echo "• Check renewal logs: tail -f $LOG_DIR/renewal_processing.log"
echo "• Check system logs: journalctl -u cron"
echo "• Verify cron is running: systemctl status cron"
echo ""
echo -e "${GREEN}Subscription renewal automation is now active!${NC}"
