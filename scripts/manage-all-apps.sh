#!/bin/bash
# Management script for all applications
# Usage: ./manage-all-apps.sh <command> [app-name]

set -e

APPS_DIR="${APPS_DIR:-/opt/apps/apps}"
COMMAND=$1
APP_NAME=$2

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

function usage() {
    echo "Usage: $0 <command> [app-name]"
    echo ""
    echo "Commands:"
    echo "  deploy-all          - Deploy all applications"
    echo "  stop-all            - Stop all applications"
    echo "  restart-all         - Restart all applications"
    echo "  status-all          - Show status of all applications"
    echo "  backup-all          - Backup all databases"
    echo "  health-check-all    - Health check all applications"
    echo "  logs <app-name>     - Show logs for specific app"
    echo "  deploy <app-name>   - Deploy specific app"
    echo "  stop <app-name>     - Stop specific app"
    echo ""
    echo "Examples:"
    echo "  $0 deploy-all"
    echo "  $0 deploy app-1"
    echo "  $0 logs app-1"
}

function deploy_app() {
    local app_dir=$1
    local app_name=$(basename $app_dir)
    
    echo -e "${YELLOW}Deploying $app_name...${NC}"
    
    # Deploy database
    if [ -d "$app_dir/db" ]; then
        cd "$app_dir/db"
        docker compose up -d
    fi
    
    # Deploy application
    if [ -d "$app_dir/docker" ]; then
        cd "$app_dir/docker"
        docker compose build --quiet
        docker compose up -d
    fi
    
    echo -e "${GREEN}✓ $app_name deployed${NC}"
}

function stop_app() {
    local app_dir=$1
    local app_name=$(basename $app_dir)
    
    echo -e "${YELLOW}Stopping $app_name...${NC}"
    
    if [ -d "$app_dir/docker" ]; then
        cd "$app_dir/docker"
        docker compose down
    fi
    
    if [ -d "$app_dir/db" ]; then
        cd "$app_dir/db"
        docker compose down
    fi
    
    echo -e "${GREEN}✓ $app_name stopped${NC}"
}

function backup_app_db() {
    local app_dir=$1
    local app_name=$(basename $app_dir)
    local backup_dir="${BACKUP_DIR:-/backups/$(date +%Y%m%d)}"
    
    mkdir -p "$backup_dir"
    
    local db_container="${app_name}-postgres"
    
    if docker ps | grep -q "$db_container"; then
        echo -e "${YELLOW}Backing up $app_name database...${NC}"
        docker exec "$db_container" pg_dump -U postgres appdb 2>/dev/null | \
            gzip > "$backup_dir/${app_name}.sql.gz" && \
            echo -e "${GREEN}✓ $app_name backed up${NC}" || \
            echo -e "${RED}✗ $app_name backup failed${NC}"
    else
        echo -e "${YELLOW}⚠ $app_name database not running${NC}"
    fi
}

function health_check_app() {
    local app_dir=$1
    local app_name=$(basename $app_dir)
    
    echo -e "${YELLOW}Checking $app_name...${NC}"
    
    cd "$app_dir/docker"
    if docker compose ps | grep -q "Up"; then
        echo -e "${GREEN}✓ $app_name is running${NC}"
    else
        echo -e "${RED}✗ $app_name is not running${NC}"
    fi
}

# Main command handling
case $COMMAND in
    deploy-all)
        echo "Deploying all applications..."
        for app_dir in "$APPS_DIR"/app-*/; do
            [ -d "$app_dir" ] || continue
            deploy_app "$app_dir"
        done
        ;;
    
    stop-all)
        echo "Stopping all applications..."
        for app_dir in "$APPS_DIR"/app-*/; do
            [ -d "$app_dir" ] || continue
            stop_app "$app_dir"
        done
        ;;
    
    restart-all)
        echo "Restarting all applications..."
        for app_dir in "$APPS_DIR"/app-*/; do
            [ -d "$app_dir" ] || continue
            stop_app "$app_dir"
            deploy_app "$app_dir"
        done
        ;;
    
    status-all)
        echo "Status of all applications:"
        for app_dir in "$APPS_DIR"/app-*/; do
            [ -d "$app_dir" ] || continue
            health_check_app "$app_dir"
        done
        ;;
    
    backup-all)
        echo "Backing up all databases..."
        for app_dir in "$APPS_DIR"/app-*/; do
            [ -d "$app_dir" ] || continue
            backup_app_db "$app_dir"
        done
        echo "Backups saved to ${BACKUP_DIR:-/backups/$(date +%Y%m%d)}"
        ;;
    
    health-check-all)
        echo "Health checking all applications..."
        for app_dir in "$APPS_DIR"/app-*/; do
            [ -d "$app_dir" ] || continue
            health_check_app "$app_dir"
        done
        ;;
    
    deploy)
        if [ -z "$APP_NAME" ]; then
            echo "Error: app-name required"
            usage
            exit 1
        fi
        deploy_app "$APPS_DIR/$APP_NAME"
        ;;
    
    stop)
        if [ -z "$APP_NAME" ]; then
            echo "Error: app-name required"
            usage
            exit 1
        fi
        stop_app "$APPS_DIR/$APP_NAME"
        ;;
    
    logs)
        if [ -z "$APP_NAME" ]; then
            echo "Error: app-name required"
            usage
            exit 1
        fi
        cd "$APPS_DIR/$APP_NAME/docker"
        docker compose logs -f
        ;;
    
    *)
        usage
        exit 1
        ;;
esac

