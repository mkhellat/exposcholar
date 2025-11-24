#!/bin/bash
#
# Database restore script: Restore Redis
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
# Usage: ./restore-redis.sh <backup-file> [redis-host] [redis-port]

set -e

# Configuration
BACKUP_FILE=${1:-""}
REDIS_HOST=${2:-"localhost"}
REDIS_PORT=${3:-"6379"}
REDIS_PASSWORD=${REDIS_PASSWORD:-""}

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Functions
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if backup file is provided
if [ -z "$BACKUP_FILE" ]; then
    log_error "Backup file is required"
    echo "Usage: $0 <backup-file> [redis-host] [redis-port]"
    echo "Example: $0 redis-backup-20240101-030000.rdb.gz localhost 6379"
    exit 1
fi

# Check if backup file exists
if [ ! -f "$BACKUP_FILE" ]; then
    log_error "Backup file '$BACKUP_FILE' not found"
    exit 1
fi

# Check if Redis is accessible
log_info "Checking Redis connection..."
if ! redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" ping > /dev/null 2>&1; then
    log_error "Cannot connect to Redis server"
    exit 1
fi

# Get Redis info
log_info "Getting Redis server information..."
REDIS_INFO=$(redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" info server)
REDIS_VERSION=$(echo "$REDIS_INFO" | grep "redis_version" | cut -d: -f2 | tr -d '\r')
REDIS_MODE=$(echo "$REDIS_INFO" | grep "redis_mode" | cut -d: -f2 | tr -d '\r')

log_info "Redis version: $REDIS_VERSION"
log_info "Redis mode: $REDIS_MODE"

# Check if Redis is in cluster mode
if [ "$REDIS_MODE" = "cluster" ]; then
    log_error "Redis cluster mode is not supported by this restore script"
    exit 1
fi

# Get current Redis data info
log_info "Getting current Redis data information..."
CURRENT_KEYS=$(redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" dbsize)
CURRENT_MEMORY=$(redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" info memory | grep "used_memory_human" | cut -d: -f2 | tr -d '\r')

log_info "Current keys: $CURRENT_KEYS"
log_info "Current memory usage: $CURRENT_MEMORY"

# Backup current Redis data (if it exists)
if [ "$CURRENT_KEYS" -gt 0 ]; then
    log_info "Creating backup of current Redis data..."
    CURRENT_BACKUP="redis-backup-before-restore-$(date +%Y%m%d-%H%M%S).rdb"
    
    # Save current data
    redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" BGSAVE
    
    # Wait for save to complete
    while [ "$(redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" LASTSAVE)" = "$(redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" LASTSAVE)" ]; do
        sleep 1
    done
    
    # Copy current RDB file
    REDIS_DIR=$(redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" config get dir | tail -n 1)
    REDIS_DBFILENAME=$(redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" config get dbfilename | tail -n 1)
    
    if [ -f "$REDIS_DIR/$REDIS_DBFILENAME" ]; then
        cp "$REDIS_DIR/$REDIS_DBFILENAME" "$CURRENT_BACKUP"
        log_info "Current Redis data backed up to: $CURRENT_BACKUP"
    else
        log_warn "Could not backup current Redis data"
    fi
else
    log_warn "Current Redis database is empty, no backup needed"
fi

# Prepare backup file
log_info "Preparing backup file..."
TEMP_BACKUP="/tmp/redis-restore-$(date +%Y%m%d-%H%M%S).rdb"

# Check if backup file is compressed
if [[ "$BACKUP_FILE" == *.gz ]]; then
    log_info "Decompressing backup file..."
    gunzip -c "$BACKUP_FILE" > "$TEMP_BACKUP"
else
    cp "$BACKUP_FILE" "$TEMP_BACKUP"
fi

# Verify backup file
if [ ! -f "$TEMP_BACKUP" ] || [ ! -s "$TEMP_BACKUP" ]; then
    log_error "Invalid backup file"
    rm -f "$TEMP_BACKUP"
    exit 1
fi

BACKUP_SIZE=$(ls -lh "$TEMP_BACKUP" | awk '{print $5}')
log_info "Backup file size: $BACKUP_SIZE"

# Stop Redis (if possible) or flush database
log_info "Preparing Redis for restoration..."

# Try to stop Redis gracefully
if redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" shutdown > /dev/null 2>&1; then
    log_info "Redis stopped gracefully"
    sleep 2
else
    log_warn "Could not stop Redis gracefully, flushing database instead"
    redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" FLUSHALL
fi

# Copy backup file to Redis data directory
log_info "Copying backup file to Redis data directory..."
REDIS_DIR=$(redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" config get dir | tail -n 1)
REDIS_DBFILENAME=$(redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" config get dbfilename | tail -n 1)

# If Redis is stopped, we need to start it first
if ! redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" ping > /dev/null 2>&1; then
    log_info "Starting Redis server..."
    # This would typically be done by systemd or Docker
    # For now, we'll assume Redis is managed externally
    sleep 5
fi

# Copy the backup file
cp "$TEMP_BACKUP" "$REDIS_DIR/$REDIS_DBFILENAME"

# Set proper permissions
chmod 644 "$REDIS_DIR/$REDIS_DBFILENAME"
chown redis:redis "$REDIS_DIR/$REDIS_DBFILENAME" 2>/dev/null || true

# Restart Redis to load the backup
log_info "Restarting Redis to load backup..."
redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" shutdown > /dev/null 2>&1 || true
sleep 3

# Wait for Redis to start
log_info "Waiting for Redis to start..."
for i in {1..30}; do
    if redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" ping > /dev/null 2>&1; then
        break
    fi
    sleep 1
done

# Verify restoration
log_info "Verifying Redis restoration..."
RESTORED_KEYS=$(redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" dbsize)
RESTORED_MEMORY=$(redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" info memory | grep "used_memory_human" | cut -d: -f2 | tr -d '\r')

if [ "$RESTORED_KEYS" -gt 0 ]; then
    log_info "Redis restoration successful!"
    log_info "Restored keys: $RESTORED_KEYS"
    log_info "Memory usage: $RESTORED_MEMORY"
    
    # Show some sample keys
    log_info "Sample keys:"
    redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" keys "*" | head -10
    
    # Show database info
    log_info "Database information:"
    redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" info keyspace
    
else
    log_error "Redis restoration failed - no keys found"
    exit 1
fi

# Clean up temporary files
rm -f "$TEMP_BACKUP"

log_info "Redis restoration completed successfully!"
log_info "Host: $REDIS_HOST:$REDIS_PORT"
log_info "Keys: $RESTORED_KEYS"
log_info "Memory: $RESTORED_MEMORY"

if [ -f "$CURRENT_BACKUP" ]; then
    log_info "Previous Redis data backed up to: $CURRENT_BACKUP"
fi
