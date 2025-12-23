# Step-by-Step: Adding app3 When app1 and app2 Are Running

**Complete example with all details for adding a new application.**

---

## 📋 Prerequisites

- app1 and app2 are already running
- Shared network exists: `shared_app_network`
- You have the app3 backend and frontend code ready

---

## 🔧 Step-by-Step Process

### Step 1: Create Directory Structure

```bash
# Navigate to apps directory
cd /opt/apps/apps

# Create app3 directories
mkdir -p app3/docker app3/db

# Verify structure
tree app3
# Should show:
# app3/
# ├── docker/
# └── db/
```

### Step 2: Copy Template Files from app1

```bash
# Copy docker-compose files
cp app1/docker/docker-compose.yml app3/docker/
cp app1/docker/Dockerfile.backend app3/docker/
cp app1/docker/Dockerfile.frontend app3/docker/

# Copy database files
cp app1/db/docker-compose.yml app3/db/
cp app1/db/init.sql app3/db/
# Create empty seed.sql if needed
touch app3/db/seed.sql
```

### Step 3: Update app3/docker/docker-compose.yml

**File before changes (copied from app1):**

```yaml
services:
  backend:
    container_name: app1-backend  # ❌ Need to change
    build:
      context: ../../app1-backend  # ❌ Need to change
      dockerfile: ../docker/Dockerfile.backend
    ports:
      - "13333:3333"  # ❌ Need to change
    environment:
      - DB_HOST=host.docker.internal
      - DB_PORT=5433  # ❌ Need to change
      - DB_NAME=app1db  # ❌ Need to change
    networks:
      - shared_network

  frontend:
    container_name: app1-frontend  # ❌ Need to change
    build:
      context: ../../app1-frontend  # ❌ Need to change
      dockerfile: ../docker/Dockerfile.frontend
    ports:
      - "13000:3000"  # ❌ Need to change
    networks:
      - shared_network
    depends_on:
      - backend

networks:
  shared_network:
    external: true
    name: shared_app_network
```

**File after changes (for app3):**

```yaml
services:
  backend:
    container_name: app3-backend  # ✅ Changed
    build:
      context: ../../app3-backend  # ✅ Changed
      dockerfile: ../docker/Dockerfile.backend
    ports:
      - "13335:3333"  # ✅ Changed (app3 = 13333 + 2)
    environment:
      - DB_HOST=host.docker.internal
      - DB_PORT=5435  # ✅ Changed (app3 = 5433 + 2)
      - DB_NAME=app3db  # ✅ Changed
    networks:
      - shared_network
    deploy:
      resources:
        limits:
          cpus: '0.5'
          memory: 512M
        reservations:
          cpus: '0.25'
          memory: 256M

  frontend:
    container_name: app3-frontend  # ✅ Changed
    build:
      context: ../../app3-frontend  # ✅ Changed
      dockerfile: ../docker/Dockerfile.frontend
    ports:
      - "13002:3000"  # ✅ Changed (app3 = 13000 + 2)
    networks:
      - shared_network
    depends_on:
      - backend
    deploy:
      resources:
        limits:
          cpus: '0.25'
          memory: 256M
        reservations:
          cpus: '0.1'
          memory: 128M

networks:
  shared_network:
    external: true
    name: shared_app_network
```

**Key Changes:**
1. `container_name`: `app1-backend` → `app3-backend`
2. `container_name`: `app1-frontend` → `app3-frontend`
3. `context`: `../../app1-backend` → `../../app3-backend`
4. `context`: `../../app1-frontend` → `../../app3-frontend`
5. Backend port: `13333` → `13335`
6. Frontend port: `13000` → `13002`
7. Database port: `5433` → `5435`
8. Database name: `app1db` → `app3db`

### Step 4: Update app3/db/docker-compose.yml

**File before changes:**

```yaml
services:
  postgres:
    container_name: app1-db  # ❌ Need to change
    image: postgres:15
    ports:
      - "5433:5432"  # ❌ Need to change
    environment:
      POSTGRES_DB: app1db  # ❌ Need to change
      POSTGRES_USER: postgres
      POSTGRES_PASSWORD: ${DB_PASSWORD}
    volumes:
      - ./data:/var/lib/postgresql/data
      - ./init.sql:/docker-entrypoint-initdb.d/01_init.sql:ro
    networks:
      - shared_network
    restart: unless-stopped

networks:
  shared_network:
    external: true
    name: shared_app_network
```

**File after changes:**

```yaml
services:
  postgres:
    container_name: app3-db  # ✅ Changed
    image: postgres:15
    ports:
      - "5435:5432"  # ✅ Changed (app3 = 5433 + 2)
    environment:
      POSTGRES_DB: app3db  # ✅ Changed
      POSTGRES_USER: postgres
      POSTGRES_PASSWORD: ${DB_PASSWORD}
    volumes:
      - ./data:/var/lib/postgresql/data
      - ./init.sql:/docker-entrypoint-initdb.d/01_init.sql:ro
    networks:
      - shared_network
    deploy:
      resources:
        limits:
          cpus: '1.0'
          memory: 1G
        reservations:
          cpus: '0.5'
          memory: 512M
    restart: unless-stopped

networks:
  shared_network:
    external: true
    name: shared_app_network
```

**Key Changes:**
1. `container_name`: `app1-db` → `app3-db`
2. Port: `5433` → `5435`
3. Database name: `app1db` → `app3db`

### Step 5: Update Database Init Script (if needed)

```bash
# Edit app3/db/init.sql if it has app-specific setup
# Make sure table names, etc. are appropriate for app3
```

### Step 6: Start Database First

```bash
# Navigate to app3 database directory
cd /opt/apps/apps/app3/db

# Start database
docker compose up -d

# Wait for database to initialize (important!)
sleep 10

# Verify database is running
docker ps | grep app3-db
# Should show: app3-db

# Check database is ready
docker exec app3-db pg_isready -U postgres
# Should show: app3-db:5432 - accepting connections
```

### Step 7: Build and Start Application

```bash
# Navigate to app3 docker directory
cd /opt/apps/apps/app3/docker

# Build images
docker compose build

# Start services
docker compose up -d

# Verify containers are running
docker compose ps
# Should show:
# app3-backend    Up
# app3-frontend   Up
```

### Step 8: Verify Everything Works

```bash
# Check all app3 containers
docker ps | grep app3
# Should show:
# app3-backend
# app3-frontend
# app3-db

# Test backend health endpoint
curl http://localhost:13335/health
# Should return: {"status":"ok"} or similar

# Test frontend
curl http://localhost:13002
# Should return HTML or redirect

# Check logs for errors
docker compose logs backend
docker compose logs frontend
```

### Step 9: Update Reverse Proxy (If Using Nginx)

If you're using a shared Nginx reverse proxy:

```bash
# Edit infrastructure/nginx/nginx.conf
# Add app3 configuration
```

**Add to nginx.conf:**

```nginx
# Upstream definitions for app3
upstream app3_backend {
    server app3-backend:3333;
}

upstream app3_frontend {
    server app3-frontend:3000;
}

# Server block for app3
server {
    listen 80;
    server_name app3.factory.local;

    location /api {
        proxy_pass http://app3_backend;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }

    location / {
        proxy_pass http://app3_frontend;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}
```

**Reload Nginx:**

```bash
cd /opt/apps/infrastructure
docker compose exec nginx nginx -s reload
```

### Step 10: Verify All Apps Are Running

```bash
# Check all apps
docker ps | grep -E "app1|app2|app3"

# Should see:
# app1-backend
# app1-frontend
# app1-db
# app2-backend
# app2-frontend
# app2-db
# app3-backend
# app3-frontend
# app3-db
```

---

## 📊 Port Summary

| App | Backend | Frontend | Database |
|-----|---------|----------|----------|
| app1 | 13333 | 13000 | 5433 |
| app2 | 13334 | 13001 | 5434 |
| app3 | 13335 | 13002 | 5435 |

---

## ✅ Checklist for Adding New App

When adding app3 (or any new app), ensure:

- [ ] Directory structure created
- [ ] docker-compose.yml files copied and updated
- [ ] Container names changed (`app3-backend`, `app3-frontend`, `app3-db`)
- [ ] Ports updated (backend, frontend, database)
- [ ] Database name updated (`app3db`)
- [ ] Build context paths updated
- [ ] Environment variables updated (DB_PORT, DB_NAME)
- [ ] Resource limits set
- [ ] Database started first
- [ ] Application built and started
- [ ] Health checks passed
- [ ] Nginx config updated (if using reverse proxy)
- [ ] All containers running

---

## 🔍 Troubleshooting

### Issue: Port Already in Use

```bash
# Check what's using the port
sudo lsof -i :13335

# If needed, change port in docker-compose.yml
```

### Issue: Container Name Conflict

```bash
# Check if container exists
docker ps -a | grep app3-backend

# Remove if exists
docker rm -f app3-backend
```

### Issue: Database Connection Failed

```bash
# Check database is running
docker ps | grep app3-db

# Check database logs
docker logs app3-db

# Verify port is correct
docker port app3-db
```

### Issue: Build Context Not Found

```bash
# Verify backend/frontend directories exist
ls -la ../../app3-backend
ls -la ../../app3-frontend

# Update context path in docker-compose.yml if needed
```

---

## 🎯 Summary

**Process:**
1. Create structure → Copy template → Update configs → Start database → Start app

**Key Changes:**
- Container names: `app1-*` → `app3-*`
- Ports: Calculate based on app number
- Database name: `app1db` → `app3db`
- Build contexts: Update paths

**Verification:**
- All containers running
- Health checks pass
- Ports accessible

This process works for adding any new app (app4, app5, etc.) - just increment the app number and ports!

