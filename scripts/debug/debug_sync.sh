#!/bin/bash

# ExpoScholar Sync Debugging Script
# This script helps debug sync issues by testing API endpoints

echo "🔍 ExpoScholar Sync Debugging Script"
echo "=================================="

# Configuration
BASE_URL="${EXPOSCHOLAR_API_BASE:-http://127.0.0.1:8000/api/v1}"
EMAIL="${EXPOSCHOLAR_DEBUG_EMAIL:-user@example.com}"
PASSWORD="${EXPOSCHOLAR_DEBUG_PASSWORD:-}"

echo "📡 Testing connection to: $BASE_URL"
echo ""

# Step 1: Test health endpoint
echo "1️⃣ Testing health endpoint..."
curl -s -w "\nHTTP Status: %{http_code}\n" "$BASE_URL/health/"
echo ""

# Step 2: Get JWT token
if [ -n "$PASSWORD" ]; then
  echo "2️⃣ Getting JWT token..."
  TOKEN_RESPONSE=$(curl -s -X POST "$BASE_URL/token/" \
    -H "Content-Type: application/json" \
    -d "{\"email\": \"$EMAIL\", \"password\": \"$PASSWORD\"}")

  ACCESS_TOKEN=$(echo "$TOKEN_RESPONSE" | grep -o '"access":"[^"]*"' | cut -d'"' -f4)

  if [ -z "$ACCESS_TOKEN" ]; then
      echo "❌ Failed to get access token. Check credentials."
      exit 1
  fi

  echo "✅ Got access token: ${ACCESS_TOKEN:0:20}..."
  AUTH_HEADER=(-H "Authorization: Bearer $ACCESS_TOKEN")
  echo ""
else
  echo "⚠️  No password provided; skipping authenticated endpoints."
  AUTH_HEADER=()
fi

# Step 3: Test booth list endpoint
echo "3️⃣ Testing booth list endpoint..."
curl -s -w "\nHTTP Status: %{http_code}\n" \
  "${AUTH_HEADER[@]}" \
  "$BASE_URL/booths/list/"
echo ""

# Step 4: Test booth create endpoint
echo "4️⃣ Testing booth create endpoint..."
BOOTH_DATA='{
  "title": "Test Booth",
  "description": "Debug test booth",
  "location": "Test Location",
  "contact_email": "test@example.com",
  "contact_phone": "123-456-7890"
}'

curl -s -w "\nHTTP Status: %{http_code}\n" \
  -X POST \
  "${AUTH_HEADER[@]}" \
  -H "Content-Type: application/json" \
  -d "$BOOTH_DATA" \
  "$BASE_URL/booths/"
echo ""

# Step 5: Test countries endpoint
echo "5️⃣ Testing countries endpoint..."
curl -s -w "\nHTTP Status: %{http_code}\n" \
  "${AUTH_HEADER[@]}" \
  "$BASE_URL/countries/"
echo ""

echo "🔍 Debugging complete!"
echo ""
echo "📋 Next steps:"
echo "1. Check Docker logs: docker logs exposcholar-server --tail=50"
echo "2. Monitor logs in real-time: docker logs -f exposcholar-server"
echo "3. Check nginx logs: sudo tail -f /var/log/nginx/exposcholar-access.log"
echo "4. Check nginx error logs: sudo tail -f /var/log/nginx/exposcholar-error.log"
