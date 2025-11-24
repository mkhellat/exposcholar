#!/bin/bash
#
# Production environment setup script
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
# This script helps set up environment variables for production
# deployment

set -e

echo "🔐 ExpoScholar Production Environment Setup"
echo "========================================"

# Check if running as root
if [[ $EUID -eq 0 ]]; then
   echo "❌ This script should not be run as root for security reasons"
   exit 1
fi

# Create environment file
ENV_FILE="/etc/exposcholar/environment"
ENV_DIR="/etc/exposcholar"

echo "📁 Creating environment directory..."
sudo mkdir -p "$ENV_DIR"
sudo chown $USER:$USER "$ENV_DIR"
sudo chmod 750 "$ENV_DIR"

# Create environment file template
cat > "$ENV_FILE" << 'EOF'
# ExpoScholar Production Environment Variables
# Generated on $(date)

# Django Settings
SECRET_KEY=CHANGE_THIS_TO_A_SECURE_RANDOM_KEY
DEBUG=False
ALLOWED_HOSTS=yourdomain.com,www.yourdomain.com

# Database
DB_NAME=exposcholar_prod
DB_USER=exposcholar_user
DB_PASSWORD=CHANGE_THIS_TO_SECURE_PASSWORD
DB_HOST=localhost
DB_PORT=5432

# Payment Gateway Settings - PRODUCTION KEYS
STRIPE_PUBLISHABLE_KEY=pk_live_YOUR_LIVE_STRIPE_PUBLISHABLE_KEY
STRIPE_SECRET_KEY=sk_live_YOUR_LIVE_STRIPE_SECRET_KEY

PAYPAL_CLIENT_ID=YOUR_LIVE_PAYPAL_CLIENT_ID
PAYPAL_CLIENT_SECRET=YOUR_LIVE_PAYPAL_CLIENT_SECRET
PAYPAL_MODE=live

# Base URL
BASE_URL=https://yourdomain.com

# Email Settings
EMAIL_HOST=smtp.yourdomain.com
EMAIL_PORT=587
EMAIL_HOST_USER=noreply@yourdomain.com
EMAIL_HOST_PASSWORD=YOUR_EMAIL_PASSWORD
DEFAULT_FROM_EMAIL=noreply@yourdomain.com

# Redis
REDIS_URL=redis://127.0.0.1:6379/1
EOF

# Set secure permissions
sudo chmod 600 "$ENV_FILE"
sudo chown $USER:$USER "$ENV_FILE"

echo "✅ Environment file created at: $ENV_FILE"
echo ""
echo "🔧 Next steps:"
echo "1. Edit $ENV_FILE with your actual production values"
echo "2. Generate a secure SECRET_KEY: python -c 'from django.core.management.utils import get_random_secret_key; print(get_random_secret_key())'"
echo "3. Set up your production database"
echo "4. Configure your payment gateway keys (Stripe/PayPal)"
echo "5. Set up SSL certificates"
echo "6. Configure your web server (nginx/apache) to use this environment file"
echo ""
echo "⚠️  SECURITY REMINDERS:"
echo "- Never commit the environment file to version control"
echo "- Use strong, unique passwords"
echo "- Enable 2FA on all payment gateway accounts"
echo "- Regularly rotate API keys"
echo "- Monitor payment logs for suspicious activity"
echo "- Use HTTPS everywhere in production"
