#!/bin/bash
#
# Database restore script: Restore Postgresql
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
# Usage: ./restore-postgresql.sh <backup-file> [database-name]

set -e

# Configuration
BACKUP_FILE=${1:-""}
DATABASE_NAME=${2:-"exposcholar"}
POSTGRES_HOST=${POSTGRES_HOST:-"localhost"}
POSTGRES_PORT=${POSTGRES_PORT:-"5432"}
POSTGRES_USER=${POSTGRES_USER:-"exposcholar"}
POSTGRES_PASSWORD=${POSTGRES_PASSWORD:-""}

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
    echo "Usage: $0 <backup-file> [database-name]"
    echo "Example: $0 exposcholar-backup-20240101-020000.sql.gz exposcholar"
    exit 1
fi

# Check if backup file exists
if [ ! -f "$BACKUP_FILE" ]; then
    log_error "Backup file '$BACKUP_FILE' not found"
    exit 1
fi

# Check if PostgreSQL is accessible
log_info "Checking PostgreSQL connection..."
if ! pg_isready -h "$POSTGRES_HOST" -p "$POSTGRES_PORT" -U "$POSTGRES_USER"; then
    log_error "Cannot connect to PostgreSQL server"
    exit 1
fi

# Create database if it doesn't exist
log_info "Creating database '$DATABASE_NAME' if it doesn't exist..."
createdb -h "$POSTGRES_HOST" -p "$POSTGRES_PORT" -U "$POSTGRES_USER" "$DATABASE_NAME" 2>/dev/null || true

# Check if database exists
if ! psql -h "$POSTGRES_HOST" -p "$POSTGRES_PORT" -U "$POSTGRES_USER" -lqt | cut -d \| -f 1 | grep -qw "$DATABASE_NAME"; then
    log_error "Database '$DATABASE_NAME' does not exist and could not be created"
    exit 1
fi

# Backup current database (if it exists and has data)
log_info "Creating backup of current database..."
CURRENT_BACKUP="backup-before-restore-$(date +%Y%m%d-%H%M%S).sql"
if pg_dump -h "$POSTGRES_HOST" -p "$POSTGRES_PORT" -U "$POSTGRES_USER" -d "$DATABASE_NAME" > "$CURRENT_BACKUP" 2>/dev/null; then
    if [ -s "$CURRENT_BACKUP" ]; then
        log_info "Current database backed up to: $CURRENT_BACKUP"
    else
        log_warn "Current database is empty, no backup needed"
        rm -f "$CURRENT_BACKUP"
    fi
else
    log_warn "Could not backup current database (may be empty or inaccessible)"
fi

# Restore database
log_info "Restoring database from '$BACKUP_FILE'..."

# Check if backup file is compressed
if [[ "$BACKUP_FILE" == *.gz ]]; then
    log_info "Decompressing backup file..."
    gunzip -c "$BACKUP_FILE" | psql -h "$POSTGRES_HOST" -p "$POSTGRES_PORT" -U "$POSTGRES_USER" -d "$DATABASE_NAME"
else
    psql -h "$POSTGRES_HOST" -p "$POSTGRES_PORT" -U "$POSTGRES_USER" -d "$DATABASE_NAME" < "$BACKUP_FILE"
fi

# Verify restoration
log_info "Verifying database restoration..."
TABLE_COUNT=$(psql -h "$POSTGRES_HOST" -p "$POSTGRES_PORT" -U "$POSTGRES_USER" -d "$DATABASE_NAME" -t -c "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'public';" | tr -d ' ')

if [ "$TABLE_COUNT" -gt 0 ]; then
    log_info "Database restoration successful! Found $TABLE_COUNT tables."
    
    # Show table information
    log_info "Database tables:"
    psql -h "$POSTGRES_HOST" -p "$POSTGRES_PORT" -U "$POSTGRES_USER" -d "$DATABASE_NAME" -c "\dt"
    
    # Show database size
    DB_SIZE=$(psql -h "$POSTGRES_HOST" -p "$POSTGRES_PORT" -U "$POSTGRES_USER" -d "$DATABASE_NAME" -t -c "SELECT pg_size_pretty(pg_database_size('$DATABASE_NAME'));" | tr -d ' ')
    log_info "Database size: $DB_SIZE"
    
else
    log_error "Database restoration failed - no tables found"
    exit 1
fi

# Update sequences (if needed)
log_info "Updating sequences..."
psql -h "$POSTGRES_HOST" -p "$POSTGRES_PORT" -U "$POSTGRES_USER" -d "$DATABASE_NAME" -c "SELECT setval(pg_get_serial_sequence(quote_ident(schemaname)||'.'||quote_ident(tablename), quote_ident(columnname)), COALESCE(MAX(quote_ident(columnname)::bigint), 1)) FROM pg_tables pt JOIN information_schema.columns c ON c.table_name = pt.tablename WHERE pt.schemaname = 'public' AND c.table_schema = 'public' AND c.column_default LIKE 'nextval%' GROUP BY schemaname, tablename, columnname;" 2>/dev/null || true

# Analyze database for optimal performance
log_info "Analyzing database for optimal performance..."
psql -h "$POSTGRES_HOST" -p "$POSTGRES_PORT" -U "$POSTGRES_USER" -d "$DATABASE_NAME" -c "ANALYZE;"

log_info "Database restoration completed successfully!"
log_info "Database: $DATABASE_NAME"
log_info "Host: $POSTGRES_HOST:$POSTGRES_PORT"
log_info "User: $POSTGRES_USER"
log_info "Tables: $TABLE_COUNT"
log_info "Size: $DB_SIZE"

if [ -f "$CURRENT_BACKUP" ]; then
    log_info "Previous database backed up to: $CURRENT_BACKUP"
fi
