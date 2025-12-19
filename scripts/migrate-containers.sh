#!/bin/bash
# Migration script to stop old containers and start new structure

set -e

echo "=========================================="
echo "Docker Structure Migration Script"
echo "=========================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

PROJECT_ROOT="/home/gmo021/hienthan/user management demo"

# Step 1: Stop old containers
echo -e "${YELLOW}Step 1: Stopping old containers...${NC}"
cd "$PROJECT_ROOT/docker"

if docker compose ps | grep -q "Up"; then
    echo "Stopping containers from old docker-compose..."
    docker compose down
    echo -e "${GREEN}✓ Old containers stopped${NC}"
else
    echo "No containers running from docker-compose.yml"
fi

# Check for individually named containers
if docker ps | grep -qE "docker-backend-1|docker-frontend-1"; then
    echo "Stopping individually named containers..."
    docker stop docker-backend-1 docker-frontend-1 2>/dev/null || true
    docker rm docker-backend-1 docker-frontend-1 2>/dev/null || true
    echo -e "${GREEN}✓ Individual containers stopped${NC}"
fi

# Step 2: Verify containers are stopped
echo ""
echo -e "${YELLOW}Step 2: Verifying containers are stopped...${NC}"
if docker ps | grep -qE "docker-backend|docker-frontend"; then
    echo -e "${RED}⚠ Warning: Some containers are still running:${NC}"
    docker ps | grep -E "docker-backend|docker-frontend"
    read -p "Force remove these containers? (y/N) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        docker rm -f $(docker ps -q --filter "name=docker-backend") 2>/dev/null || true
        docker rm -f $(docker ps -q --filter "name=docker-frontend") 2>/dev/null || true
        echo -e "${GREEN}✓ Containers force removed${NC}"
    fi
else
    echo -e "${GREEN}✓ All old containers stopped${NC}"
fi

# Step 3: Start database (if not already running with new config)
echo ""
echo -e "${YELLOW}Step 3: Starting database...${NC}"
cd "$PROJECT_ROOT/db"

if docker ps | grep -q "user_mgmt_postgres"; then
    echo "Database container already running"
    # Check if it's using the new config
    if docker inspect user_mgmt_postgres | grep -q "db/docker-compose.yml\|db/init.sql"; then
        echo -e "${GREEN}✓ Database is using new configuration${NC}"
    else
        echo -e "${YELLOW}⚠ Database might be using old config. Restarting...${NC}"
        docker compose down
        docker compose up -d
    fi
else
    echo "Starting database with new configuration..."
    docker compose up -d
    echo -e "${GREEN}✓ Database started${NC}"
fi

# Wait for database to be ready
echo "Waiting for database to be ready..."
timeout=30
while [ $timeout -gt 0 ]; do
    if docker exec user_mgmt_postgres pg_isready -U postgres -d testdb >/dev/null 2>&1; then
        echo -e "${GREEN}✓ Database is ready${NC}"
        break
    fi
    sleep 1
    timeout=$((timeout - 1))
done

if [ $timeout -eq 0 ]; then
    echo -e "${RED}✗ Database did not become ready in time${NC}"
    exit 1
fi

# Step 4: Start application services
echo ""
echo -e "${YELLOW}Step 4: Starting application services...${NC}"
cd "$PROJECT_ROOT/docker"

echo "Building images (if needed)..."
docker compose build

echo "Starting services..."
docker compose up -d

echo -e "${GREEN}✓ Application services started${NC}"

# Step 5: Verify everything is running
echo ""
echo -e "${YELLOW}Step 5: Verifying services...${NC}"
sleep 5

echo "Container status:"
docker compose ps

echo ""
echo "Testing endpoints:"
if curl -f http://localhost:13333/health >/dev/null 2>&1; then
    echo -e "${GREEN}✓ Backend is responding${NC}"
else
    echo -e "${RED}✗ Backend is not responding${NC}"
    echo "Check logs with: cd docker && docker compose logs backend"
fi

if curl -f http://localhost:13000 >/dev/null 2>&1; then
    echo -e "${GREEN}✓ Frontend is responding${NC}"
else
    echo -e "${YELLOW}⚠ Frontend might still be starting...${NC}"
    echo "Check logs with: cd docker && docker compose logs frontend"
fi

echo ""
echo -e "${GREEN}=========================================="
echo "Migration Complete!"
echo "==========================================${NC}"
echo ""
echo "Useful commands:"
echo "  View logs:    cd docker && docker compose logs -f"
echo "  Check status: cd docker && docker compose ps"
echo "  Stop all:     cd docker && docker compose down"
echo ""

