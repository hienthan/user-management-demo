#!/bin/bash
# Script to create a new app from template
# Usage: ./create-new-app.sh <app-name> <app-number>
# Example: ./create-new-app.sh app3 3

set -e

APP_NAME=$1
APP_NUMBER=$2
APPS_DIR="${APPS_DIR:-/opt/apps/apps}"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

function usage() {
    echo "Usage: $0 <app-name> <app-number>"
    echo ""
    echo "Examples:"
    echo "  $0 app3 3"
    echo "  $0 inventory 5"
    echo "  $0 production 10"
    exit 1
}

# Validate arguments
if [ -z "$APP_NAME" ] || [ -z "$APP_NUMBER" ]; then
    echo -e "${RED}Error: Both app-name and app-number are required${NC}"
    usage
fi

# Calculate ports
BACKEND_PORT=$((13333 + APP_NUMBER - 1))
FRONTEND_PORT=$((13000 + APP_NUMBER - 1))
DB_PORT=$((5433 + APP_NUMBER - 1))

echo -e "${YELLOW}Creating $APP_NAME (app #$APP_NUMBER)${NC}"
echo "Backend port: $BACKEND_PORT"
echo "Frontend port: $FRONTEND_PORT"
echo "Database port: $DB_PORT"
echo ""

# Check if app already exists
if [ -d "$APPS_DIR/$APP_NAME" ]; then
    echo -e "${RED}Error: $APP_NAME already exists${NC}"
    exit 1
fi

# Check if template exists
TEMPLATE_DIR="$APPS_DIR/app1"
if [ ! -d "$TEMPLATE_DIR" ]; then
    echo -e "${RED}Error: Template app1 not found at $TEMPLATE_DIR${NC}"
    exit 1
fi

# Create directory structure
echo -e "${YELLOW}Creating directory structure...${NC}"
mkdir -p "$APPS_DIR/$APP_NAME/docker"
mkdir -p "$APPS_DIR/$APP_NAME/db"

# Copy template files
echo -e "${YELLOW}Copying template files...${NC}"
cp "$TEMPLATE_DIR/docker/docker-compose.yml" "$APPS_DIR/$APP_NAME/docker/"
cp "$TEMPLATE_DIR/docker/Dockerfile.backend" "$APPS_DIR/$APP_NAME/docker/"
cp "$TEMPLATE_DIR/docker/Dockerfile.frontend" "$APPS_DIR/$APP_NAME/docker/"

cp "$TEMPLATE_DIR/db/docker-compose.yml" "$APPS_DIR/$APP_NAME/db/"
cp "$TEMPLATE_DIR/db/init.sql" "$APPS_DIR/$APP_NAME/db/" 2>/dev/null || touch "$APPS_DIR/$APP_NAME/db/init.sql"
touch "$APPS_DIR/$APP_NAME/db/seed.sql"

# Update docker-compose.yml
echo -e "${YELLOW}Updating docker-compose.yml...${NC}"
cd "$APPS_DIR/$APP_NAME/docker"

# Replace container names
sed -i "s/app1-backend/${APP_NAME}-backend/g" docker-compose.yml
sed -i "s/app1-frontend/${APP_NAME}-frontend/g" docker-compose.yml

# Replace ports
sed -i "s/13333:3333/${BACKEND_PORT}:3333/g" docker-compose.yml
sed -i "s/13000:3000/${FRONTEND_PORT}:3000/g" docker-compose.yml

# Replace build contexts
sed -i "s|../../app1-backend|../../${APP_NAME}-backend|g" docker-compose.yml
sed -i "s|../../app1-frontend|../../${APP_NAME}-frontend|g" docker-compose.yml
sed -i "s|app1-backend/.env.docker|${APP_NAME}-backend/.env.docker|g" docker-compose.yml
sed -i "s|app1-frontend/.env.docker|${APP_NAME}-frontend/.env.docker|g" docker-compose.yml

# Replace database port and name
sed -i "s/DB_PORT=5433/DB_PORT=${DB_PORT}/g" docker-compose.yml
sed -i "s/DB_DATABASE=app1db/DB_DATABASE=${APP_NAME}db/g" docker-compose.yml
sed -i "s/app1db/${APP_NAME}db/g" docker-compose.yml

# Update db/docker-compose.yml
echo -e "${YELLOW}Updating database configuration...${NC}"
cd "../db"

# Replace container name
sed -i "s/app1-db/${APP_NAME}-db/g" docker-compose.yml

# Replace port
sed -i "s/5433:5432/${DB_PORT}:5432/g" docker-compose.yml

# Replace database name
sed -i "s/POSTGRES_DB: app1db/POSTGRES_DB: ${APP_NAME}db/g" docker-compose.yml
sed -i "s/app1db/${APP_NAME}db/g" docker-compose.yml

# Update healthcheck
sed -i "s/pg_isready -U postgres -d app1db/pg_isready -U postgres -d ${APP_NAME}db/g" docker-compose.yml

echo -e "${GREEN}✓ $APP_NAME created successfully!${NC}"
echo ""
echo "Next steps:"
echo "1. Ensure backend and frontend code exist:"
echo "   - ../../${APP_NAME}-backend"
echo "   - ../../${APP_NAME}-frontend"
echo ""
echo "2. Start database:"
echo "   cd $APPS_DIR/$APP_NAME/db"
echo "   docker compose up -d"
echo ""
echo "3. Start application:"
echo "   cd $APPS_DIR/$APP_NAME/docker"
echo "   docker compose build"
echo "   docker compose up -d"
echo ""
echo "4. Verify:"
echo "   curl http://localhost:$BACKEND_PORT/health"
echo "   curl http://localhost:$FRONTEND_PORT"

