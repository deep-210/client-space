#!/bin/bash

# Database Setup Script
# This script helps set up the database with migrations and seed data

set -e  # Exit on any error

# Configuration
DB_HOST="${DB_HOST:-localhost}"
DB_PORT="${DB_PORT:-5432}"
DB_NAME="${DB_NAME:-taskmanager}"
DB_USER="${DB_USER:-postgres}"
DB_PASSWORD="${DB_PASSWORD:-}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Helper functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if PostgreSQL is running
check_postgres() {
    log_info "Checking PostgreSQL connection..."
    
    if command -v pg_isready >/dev/null 2>&1; then
        if pg_isready -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" >/dev/null 2>&1; then
            log_success "PostgreSQL is running"
            return 0
        else
            log_error "PostgreSQL is not responding"
            return 1
        fi
    else
        log_error "pg_isready not found. Please ensure PostgreSQL client tools are installed."
        return 1
    fi
}

# Create database if it doesn't exist
create_database() {
    log_info "Checking if database exists..."
    
    PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname='$DB_NAME'" | grep -q 1
    
    if [ $? -ne 0 ]; then
        log_info "Creating database '$DB_NAME'..."
        PGPASSWORD="$DB_PASSWORD" createdb -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" "$DB_NAME"
        log_success "Database created"
    else
        log_info "Database '$DB_NAME' already exists"
    fi
}

# Run migration
run_migration() {
    local migration_file="$1"
    local description="$2"
    
    log_info "Running migration: $description"
    log_info "File: $migration_file"
    
    if [ ! -f "$migration_file" ]; then
        log_error "Migration file not found: $migration_file"
        return 1
    fi
    
    PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -f "$migration_file"
    
    if [ $? -eq 0 ]; then
        log_success "Migration completed: $description"
    else
        log_error "Migration failed: $description"
        return 1
    fi
}

# Run seed data
run_seed_data() {
    local seed_file="$1"
    
    log_info "Loading seed data from: $seed_file"
    
    if [ ! -f "$seed_file" ]; then
        log_error "Seed file not found: $seed_file"
        return 1
    fi
    
    log_warning "This will insert test data into your database"
    read -p "Continue? (y/N): " -n 1 -r
    echo
    
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -f "$seed_file"
        
        if [ $? -eq 0 ]; then
            log_success "Seed data loaded successfully"
        else
            log_error "Failed to load seed data"
            return 1
        fi
    else
        log_info "Skipping seed data"
    fi
}

# Test the schema
test_schema() {
    log_info "Testing schema and RLS policies..."
    
    # Test basic connectivity
    PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -c "SELECT 'Connection successful' as status;"
    
    # Test tables exist
    log_info "Checking tables..."
    PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -c "
        SELECT table_name 
        FROM information_schema.tables 
        WHERE table_schema = 'public' 
        AND table_type = 'BASE TABLE'
        ORDER BY table_name;
    "
    
    # Test RLS is enabled
    log_info "Checking Row Level Security..."
    PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -c "
        SELECT schemaname, tablename, rowsecurity 
        FROM pg_tables 
        WHERE schemaname = 'public' 
        AND tablename IN ('workspaces', 'members', 'lists', 'tasks', 'comments')
        ORDER BY tablename;
    "
}

# Show usage
show_usage() {
    echo "Database Setup Script"
    echo ""
    echo "Usage: $0 [OPTIONS] [COMMAND]"
    echo ""
    echo "Commands:"
    echo "  setup         Full setup (create DB + migrate + optional seed)"
    echo "  migrate       Run database migrations only"
    echo "  seed          Load test data only"
    echo "  test          Test schema and RLS policies"
    echo "  drop          Drop the database (DANGEROUS!)"
    echo ""
    echo "Options:"
    echo "  -h, --host    Database host (default: localhost)"
    echo "  -p, --port    Database port (default: 5432)"
    echo "  -d, --dbname  Database name (default: taskmanager)"
    echo "  -u, --user    Database user (default: postgres)"
    echo "  --password    Database password"
    echo "  --help        Show this help"
    echo ""
    echo "Environment variables:"
    echo "  DB_HOST, DB_PORT, DB_NAME, DB_USER, DB_PASSWORD"
    echo ""
    echo "Examples:"
    echo "  $0 setup"
    echo "  $0 migrate"
    echo "  $0 -h localhost -p 5432 -d mydb setup"
    echo "  DB_PASSWORD=secret $0 setup"
}

# Drop database
drop_database() {
    log_warning "This will permanently delete the database '$DB_NAME'"
    read -p "Are you sure? Type 'DROP' to confirm: " confirm
    
    if [ "$confirm" = "DROP" ]; then
        log_info "Dropping database '$DB_NAME'..."
        PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d postgres -c "DROP DATABASE $DB_NAME;"
        log_success "Database dropped"
    else
        log_info "Database drop cancelled"
    fi
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--host)
            DB_HOST="$2"
            shift 2
            ;;
        -p|--port)
            DB_PORT="$2"
            shift 2
            ;;
        -d|--dbname)
            DB_NAME="$2"
            shift 2
            ;;
        -u|--user)
            DB_USER="$2"
            shift 2
            ;;
        --password)
            DB_PASSWORD="$2"
            shift 2
            ;;
        --help)
            show_usage
            exit 0
            ;;
        setup|migrate|seed|test|drop)
            COMMAND="$1"
            shift
            ;;
        *)
            log_error "Unknown option: $1"
            show_usage
            exit 1
            ;;
    esac
done

# Main logic
main() {
    case "${COMMAND:-setup}" in
        setup)
            check_postgres || exit 1
            create_database || exit 1
            run_migration "database/migrations/001_initial_schema.sql" "Initial Schema"
            
            # Ask if user wants to load seed data
            if [ "$1" != "--no-seed" ]; then
                echo
                read -p "Load test data? (y/N): " -n 1 -r
                echo
                if [[ $REPLY =~ ^[Yy]$ ]]; then
                    run_seed_data "database/seeds/001_test_data.sql"
                fi
            fi
            
            echo
            test_schema
            ;;
        migrate)
            check_postgres || exit 1
            run_migration "database/migrations/001_initial_schema.sql" "Initial Schema"
            ;;
        seed)
            check_postgres || exit 1
            run_seed_data "database/seeds/001_test_data.sql"
            ;;
        test)
            check_postgres || exit 1
            test_schema
            ;;
        drop)
            check_postgres || exit 1
            drop_database
            ;;
        *)
            log_error "Unknown command: $COMMAND"
            show_usage
            exit 1
            ;;
    esac
}

# Show configuration
log_info "Database Configuration:"
log_info "  Host: $DB_HOST"
log_info "  Port: $DB_PORT"
log_info "  Database: $DB_NAME"
log_info "  User: $DB_USER"
echo

# Run main function
main "$@"