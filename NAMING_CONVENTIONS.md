# Naming Conventions & Resource Configuration Guide

**For managing 40 internal factory applications with specific ports and databases.**

---

## 📛 Container Naming Convention

### Standard Format

```
{app-name}-{service-type}
```

### Examples

| App | Backend Container | Frontend Container | Database Container |
|-----|------------------|-------------------|-------------------|
| app1 | `app1-backend` | `app1-frontend` | `app1-db` |
| app2 | `app2-backend` | `app2-frontend` | `app2-db` |
| app3 | `app3-backend` | `app3-frontend` | `app3-db` |
| inventory | `inventory-backend` | `inventory-frontend` | `inventory-db` |
| production | `production-backend` | `production-frontend` | `production-db` |

### ✅ Your Proposed Names Are Good!

- `app1-backend`, `app2-backend` ✅
- `app1-frontend`, `app2-frontend` ✅
- `app1-db`, `app2-db` ✅

**Alternative (if you prefer):**
- `app1-postgres`, `app2-postgres` (more descriptive)

---

## 🔢 Port Allocation Strategy

### Port Ranges

```
Backend:  13333-13372 (40 ports: 13333 + app_number - 1)
Frontend: 13000-13039 (40 ports: 13000 + app_number - 1)
Database: 5433-5472   (40 ports: 5433 + app_number - 1)
```

### Port Assignment Table

| App | Backend Port | Frontend Port | Database Port |
|-----|-------------|---------------|---------------|
| app1 | 13333 | 13000 | 5433 |
| app2 | 13334 | 13001 | 5434 |
| app3 | 13335 | 13002 | 5435 |
| ... | ... | ... | ... |
| app40 | 13372 | 13039 | 5472 |

### Port Configuration in docker-compose.yml

```yaml
# app1/docker/docker-compose.yml
services:
  backend:
    ports:
      - "13333:3333"  # app1 backend
  
  frontend:
    ports:
      - "13000:3000"  # app1 frontend

# app1/db/docker-compose.yml
services:
  postgres:
    ports:
      - "5433:5432"  # app1 database
```

---

## 💾 Resource Configuration Guide

### How to Determine Resource Needs

#### Step 1: Monitor Current Usage

```bash
# Check current app resource usage
docker stats app1-backend app1-frontend app1-db

# Or for all containers
docker stats
```

#### Step 2: Set Initial Limits (Conservative)

Start with conservative limits, then adjust based on actual usage:

```yaml
# Small app (simple CRUD, few users)
backend:
  deploy:
    resources:
      limits:
        cpus: '0.5'
        memory: 512M
      reservations:
        cpus: '0.25'
        memory: 256M

frontend:
  deploy:
    resources:
      limits:
        cpus: '0.25'
        memory: 256M
      reservations:
        cpus: '0.1'
        memory: 128M

postgres:
  deploy:
    resources:
      limits:
        cpus: '1.0'
        memory: 1G
      reservations:
        cpus: '0.5'
        memory: 512M
```

#### Step 3: Resource Tiers

Based on app complexity:

**Tier 1: Small Apps** (Simple CRUD, < 50 users)
- Backend: 0.5 CPU, 512MB RAM
- Frontend: 0.25 CPU, 256MB RAM
- Database: 1.0 CPU, 1GB RAM

**Tier 2: Medium Apps** (Moderate complexity, 50-200 users)
- Backend: 1.0 CPU, 1GB RAM
- Frontend: 0.5 CPU, 512MB RAM
- Database: 2.0 CPU, 2GB RAM

**Tier 3: Large Apps** (Complex, > 200 users)
- Backend: 2.0 CPU, 2GB RAM
- Frontend: 1.0 CPU, 512MB RAM
- Database: 4.0 CPU, 4GB RAM

---

## 📋 Complete Example: App Structure

### Directory Structure

```
/opt/apps/
├── apps/
│   ├── app1/
│   │   ├── docker/
│   │   │   ├── docker-compose.yml
│   │   │   ├── Dockerfile.backend
│   │   │   └── Dockerfile.frontend
│   │   └── db/
│   │       ├── docker-compose.yml
│   │       ├── init.sql
│   │       └── seed.sql
│   │
│   ├── app2/
│   │   └── [same structure]
│   │
│   └── app3/
│       └── [same structure]
```

### Example: app1/docker/docker-compose.yml

```yaml
services:
  backend:
    container_name: app1-backend
    build:
      context: ../../app1-backend
      dockerfile: ../docker/Dockerfile.backend
    ports:
      - "13333:3333"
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
    environment:
      - DB_HOST=host.docker.internal
      - DB_PORT=5433
      - DB_NAME=app1db

  frontend:
    container_name: app1-frontend
    build:
      context: ../../app1-frontend
      dockerfile: ../docker/Dockerfile.frontend
    ports:
      - "13000:3000"
    networks:
      - shared_network
    deploy:
      resources:
        limits:
          cpus: '0.25'
          memory: 256M
        reservations:
          cpus: '0.1'
          memory: 128M
    depends_on:
      - backend

networks:
  shared_network:
    external: true
    name: shared_app_network
```

### Example: app1/db/docker-compose.yml

```yaml
services:
  postgres:
    container_name: app1-db
    image: postgres:15
    ports:
      - "5433:5432"
    environment:
      POSTGRES_DB: app1db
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

---

## ➕ Adding a New App (Step-by-Step Example)

### Scenario: Adding app3 when app1 and app2 are already running

#### Step 1: Create Directory Structure

```bash
cd /opt/apps/apps
mkdir -p app3/docker app3/db
```

#### Step 2: Copy Template from Existing App

```bash
# Copy docker-compose files
cp app1/docker/docker-compose.yml app3/docker/
cp app1/docker/Dockerfile.backend app3/docker/
cp app1/docker/Dockerfile.frontend app3/docker/

cp app1/db/docker-compose.yml app3/db/
cp app1/db/init.sql app3/db/
```

#### Step 3: Update app3/docker/docker-compose.yml

**Change container names:**
```yaml
# Before (from app1)
container_name: app1-backend
container_name: app1-frontend

# After (for app3)
container_name: app3-backend
container_name: app3-frontend
```

**Change ports:**
```yaml
# Before (app1 ports)
ports:
  - "13333:3333"  # backend
  - "13000:3000"  # frontend

# After (app3 ports)
ports:
  - "13335:3333"  # backend (app3 = port 13333 + 2)
  - "13002:3000"  # frontend (app3 = port 13000 + 2)
```

**Change resource limits (if needed):**
```yaml
# Adjust based on app3's requirements
deploy:
  resources:
    limits:
      cpus: '0.5'      # Adjust if app3 needs more
      memory: 512M
```

**Change environment variables:**
```yaml
environment:
  - DB_HOST=host.docker.internal
  - DB_PORT=5435        # app3 database port
  - DB_NAME=app3db      # app3 database name
```

#### Step 4: Update app3/db/docker-compose.yml

**Change container name:**
```yaml
# Before
container_name: app1-db

# After
container_name: app3-db
```

**Change port:**
```yaml
# Before
ports:
  - "5433:5432"

# After
ports:
  - "5435:5432"  # app3 database port
```

**Change database name:**
```yaml
# Before
POSTGRES_DB: app1db

# After
POSTGRES_DB: app3db
```

#### Step 5: Update Shared Infrastructure (Nginx) - Optional

If using reverse proxy, add app3 configuration:

```nginx
# infrastructure/nginx/nginx.conf

# Add upstream for app3
upstream app3_backend {
    server app3-backend:3333;
}

upstream app3_frontend {
    server app3-frontend:3000;
}

# Add server block for app3
server {
    listen 80;
    server_name app3.factory.local;

    location /api {
        proxy_pass http://app3_backend;
    }

    location / {
        proxy_pass http://app3_frontend;
    }
}
```

#### Step 6: Build and Start app3

```bash
# Start database first
cd /opt/apps/apps/app3/db
docker compose up -d

# Wait a few seconds for database to initialize
sleep 5

# Build and start application
cd ../docker
docker compose build
docker compose up -d

# Verify it's running
docker compose ps
```

#### Step 7: Verify Everything Works

```bash
# Check containers are running
docker ps | grep app3

# Should see:
# app3-backend
# app3-frontend
# app3-db

# Test endpoints
curl http://localhost:13335/health  # Backend
curl http://localhost:13002          # Frontend

# Check database connection
docker exec app3-db pg_isready -U postgres
```

#### Step 8: Update Management Scripts (Optional)

If using management scripts, app3 will be automatically included if scripts scan the `apps/` directory.

---

## 📊 Resource Monitoring & Adjustment

### Check Resource Usage

```bash
# Check specific app
docker stats app3-backend app3-frontend app3-db

# Check all apps
docker stats

# Check resource limits
docker inspect app3-backend | grep -A 10 Resources
```

### Adjust Resources Based on Usage

If an app consistently uses more resources:

```bash
# 1. Stop the app
cd /opt/apps/apps/app3/docker
docker compose down

# 2. Edit docker-compose.yml - increase limits
# Change memory from 512M to 1G, etc.

# 3. Restart
docker compose up -d
```

---

## 📝 Quick Reference: Port Calculation

```bash
# Formula for app number N:
BACKEND_PORT=$((13333 + N - 1))
FRONTEND_PORT=$((13000 + N - 1))
DB_PORT=$((5433 + N - 1))

# Example for app3 (N=3):
# BACKEND_PORT = 13333 + 3 - 1 = 13335
# FRONTEND_PORT = 13000 + 3 - 1 = 13002
# DB_PORT = 5433 + 3 - 1 = 5435
```

---

## ✅ Naming Convention Checklist

When adding a new app, ensure:

- [ ] Container names: `{app-name}-{service}` format
- [ ] Ports follow the allocation table
- [ ] Database name: `{app-name}db` (e.g., `app3db`)
- [ ] Network: Use `shared_network` (external)
- [ ] Resource limits set appropriately
- [ ] Environment variables updated
- [ ] Nginx config updated (if using reverse proxy)

---

## 🎯 Summary

**Container Naming:**
- ✅ `app1-backend`, `app2-backend`, `app3-backend`
- ✅ `app1-frontend`, `app2-frontend`, `app3-frontend`
- ✅ `app1-db`, `app2-db`, `app3-db`

**Adding New App:**
1. Create directory structure
2. Copy and modify docker-compose files
3. Update container names, ports, database names
4. Build and start
5. Verify

**Resource Sizing:**
- Start conservative (Tier 1)
- Monitor usage
- Adjust as needed

This structure scales easily to 40 apps while keeping each app isolated and manageable!

