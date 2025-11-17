#!/bin/bash

# Setup script for subscription expiration cron job
# This script sets up a daily cron job to check for expired subscriptions

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
VENV_PATH="$PROJECT_DIR/.venv"
MANAGE_PY="$PROJECT_DIR/manage.py"

# Check if virtual environment exists
if [ ! -d "$VENV_PATH" ]; then
    echo "Error: Virtual environment not found at $VENV_PATH"
    echo "Please ensure the .venv directory exists in the server folder"
    exit 1
fi

# Check if manage.py exists
if [ ! -f "$MANAGE_PY" ]; then
    echo "Error: manage.py not found at $MANAGE_PY"
    exit 1
fi

# Create the cron job entry
CRON_ENTRY="0 2 * * * cd $PROJECT_DIR && $VENV_PATH/bin/python $MANAGE_PY expired_subscriptions >> /var/log/exposcholar_subscription_expiry.log 2>&1"

echo "Setting up subscription expiration cron job..."
echo "Cron entry: $CRON_ENTRY"
echo ""

# Add to crontab
(crontab -l 2>/dev/null; echo "$CRON_ENTRY") | crontab -

if [ $? -eq 0 ]; then
    echo "✅ Cron job added successfully!"
    echo ""
    echo "The subscription expiration check will run daily at 2:00 AM"
    echo "Logs will be written to: /var/log/exposcholar_subscription_expiry.log"
    echo ""
    echo "To test the command manually, run:"
    echo "  cd $PROJECT_DIR && $VENV_PATH/bin/python $MANAGE_PY expired_subscriptions --dry-run"
    echo ""
    echo "To view current crontab:"
    echo "  crontab -l"
    echo ""
    echo "To remove the cron job:"
    echo "  crontab -e  # then delete the line with expired_subscriptions"
else
    echo "❌ Failed to add cron job"
    exit 1
fi
