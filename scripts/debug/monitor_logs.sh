#!/bin/bash

# Docker Log Monitoring Script for ExpoScholar Sync Debugging

echo "🐳 ExpoScholar Docker Log Monitor"
echo "=============================="

# Check if containers are running
SERVER_CONTAINER="${DOCKER_SERVER_CONTAINER:-exposcholar-server}"
DB_CONTAINER="${DOCKER_DB_CONTAINER:-exposcholar-postgres}"
REDIS_CONTAINER="${DOCKER_REDIS_CONTAINER:-exposcholar-redis}"

echo "📋 Checking container status..."
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" | grep -E "$SERVER_CONTAINER|$DB_CONTAINER|$REDIS_CONTAINER"

echo ""
echo "📊 Container resource usage..."
docker stats --no-stream --format "table {{.Container}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.NetIO}}" | grep -E "$SERVER_CONTAINER|$DB_CONTAINER|$REDIS_CONTAINER"

echo ""
echo "📝 Recent server logs (last 50 lines)..."
echo "=========================================="
docker logs "$SERVER_CONTAINER" --tail=50

echo ""
echo "📝 Recent postgres logs (last 20 lines)..."
echo "=========================================="
docker logs "$DB_CONTAINER" --tail=20

echo ""
echo "📝 Recent redis logs (last 20 lines)..."
echo "======================================"
docker logs "$REDIS_CONTAINER" --tail=20

echo ""
echo "🔄 Starting real-time log monitoring..."
echo "Press Ctrl+C to stop"
echo "======================================"

# Start monitoring all containers
docker logs -f "$SERVER_CONTAINER" "$DB_CONTAINER" "$REDIS_CONTAINER"
