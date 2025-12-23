# Multi-Application Docker Architecture Guide

**Managing 40+ applications on a single server?** This guide covers best practices and recommended structures.

---

## 🎯 Your Current Structure (Per Application)

```
app-1/
├── docker/
│   ├── docker-compose.yml
│   ├── Dockerfile.backend
│   └── Dockerfile.frontend
├── db/
│   ├── docker-compose.yml
│   ├── init.sql
│   └── seed.sql
├── backend/ (separate repo)
└── frontend/ (separate repo)
```

**Question**: Should you replicate this 40 times?

---

## ✅ What's Good About Your Current Structure

1. **✅ Separate databases per app** - **CORRECT** for production
   - Data isolation
   - Independent backups
   - Security boundaries
   - Independent scaling

2. **✅ Separate docker-compose files** - **CORRECT**
   - Independent lifecycle management
   - Easier debugging
   - Clear ownership

3. **✅ Docker-centric structure** - **GOOD**
   - Infrastructure as code
   - Version controlled
   - Reproducible

---

## ⚠️ Challenges with 40 Separate Setups

### 1. Resource Management
- **40 PostgreSQL containers** = High memory usage (~2-4GB each)
- **80 application containers** (40 backend + 40 frontend)
- **120+ total containers** = Resource contention

### 2. Network Management
- 40 separate networks (if not shared)
- Port conflicts
- Complex routing

### 3. Monitoring & Logging
- Scattered logs across 40 locations
- No centralized monitoring
- Hard to track overall health

### 4. Maintenance Overhead
- 40 places to update Dockerfiles
- 40 places to manage secrets
- 40 places to configure backups

---

## 🏗️ Recommended Architecture for 40 Apps

### Option 1: Shared Infrastructure + Per-App Isolation (RECOMMENDED)

```
server/
├── infrastructure/              # Shared services
│   ├── docker-compose.yml     # Nginx, monitoring, logging
│   ├── nginx/
│   │   └── nginx.conf         # Reverse proxy for all apps
│   ├── monitoring/
│   │   └── prometheus.yml     # Centralized monitoring
│   └── logging/
│       └── docker-compose.yml # Centralized logging (ELK/Vector)
│
├── apps/                       # All applications
│   ├── app-1/
│   │   ├── docker/
│   │   │   ├── docker-compose.yml
│   │   │   ├── Dockerfile.backend
│   │   │   └── Dockerfile.frontend
│   │   └── db/
│   │       ├── docker-compose.yml
│   │       ├── init.sql
│   │       └── seed.sql
│   │
│   ├── app-2/
│   │   └── [same structure]
│   │
│   └── app-40/
│       └── [same structure]
│
└── scripts/                    # Management scripts
    ├── deploy-all.sh
    ├── backup-all-dbs.sh
    └── health-check-all.sh
```

### Option 2: Centralized Database Cluster (Advanced)

```
server/
├── infrastructure/
│   ├── postgres-cluster/      # Shared PostgreSQL cluster
│   │   └── docker-compose.yml # 1-3 PostgreSQL instances
│   └── [other shared services]
│
└── apps/
    └── app-1/
        └── docker/
            └── docker-compose.yml  # Only app containers
            # Database connection via shared cluster
```

**Note**: This requires database-level isolation (different databases, not containers)

---

## 📋 Best Practices for Multi-App Setup

### 1. Shared Reverse Proxy (Nginx/Traefik)

**Why**: Single entry point, SSL termination, routing

```nginx
# infrastructure/nginx/nginx.conf
upstream app1_backend {
    server app-1-backend:3333;
}
upstream app1_frontend {
    server app-1-frontend:3000;
}

server {
    listen 80;
    server_name app1.example.com;
    
    location /api {
        proxy_pass http://app1_backend;
    }
    
    location / {
        proxy_pass http://app1_frontend;
    }
}
```

**Benefits**:
- Single port (80/443) for all apps
- Domain-based routing
- SSL termination in one place
- Load balancing

### 2. Shared Network

```yaml
# infrastructure/docker-compose.yml
networks:
  shared_network:
    driver: bridge
    name: shared_app_network
```

```yaml
# apps/app-1/docker/docker-compose.yml
networks:
  default:
    external: true
    name: shared_app_network
```

**Benefits**:
- Apps can communicate if needed
- Easier monitoring
- Simplified networking

### 3. Centralized Logging

```yaml
# infrastructure/logging/docker-compose.yml
services:
  vector:
    image: timberio/vector:latest
    volumes:
      - /var/lib/docker/containers:/var/lib/docker/containers:ro
      - ./vector.yml:/etc/vector/vector.yml
```

**Benefits**:
- All logs in one place
- Easy searching
- Better debugging

### 4. Resource Limits Per App

```yaml
# apps/app-1/docker/docker-compose.yml
services:
  backend:
    deploy:
      resources:
        limits:
          cpus: '0.5'
          memory: 512M
        reservations:
          cpus: '0.25'
          memory: 256M
  
  postgres:
    deploy:
      resources:
        limits:
          cpus: '1.0'
          memory: 1G
```

**Why**: Prevent one app from consuming all resources

### 5. Naming Convention

```bash
# Consistent naming
app-1-backend
app-1-frontend
app-1-postgres

app-2-backend
app-2-frontend
app-2-postgres
```

**Benefits**:
- Easy identification
- Scriptable management
- Clear ownership

### 6. Port Management Strategy

**Option A: Fixed Ports Per App**
```
App 1: Backend 13333, Frontend 13000, DB 5433
App 2: Backend 13334, Frontend 13001, DB 5434
App 3: Backend 13335, Frontend 13002, DB 5435
...
```

**Option B: Reverse Proxy Only (RECOMMENDED)**
```
All apps: Only expose to shared network
External access: Via Nginx reverse proxy (port 80/443)
```

### 7. Database Strategy

**Option A: One Container Per App (Your Current)**
- ✅ Complete isolation
- ✅ Independent backups
- ✅ Easy to move apps
- ❌ Higher memory usage

**Option B: Shared PostgreSQL Cluster**
- ✅ Lower memory usage
- ✅ Better resource utilization
- ❌ More complex setup
- ❌ Single point of failure risk

**Recommendation**: **Option A** for production (better isolation)

---

## 🛠️ Management Scripts

### Deploy All Apps

```bash
#!/bin/bash
# scripts/deploy-all.sh

APPS_DIR="/path/to/apps"

for app_dir in $APPS_DIR/app-*/; do
    app_name=$(basename $app_dir)
    echo "Deploying $app_name..."
    
    cd "$app_dir/db"
    docker compose up -d
    
    cd "../docker"
    docker compose build
    docker compose up -d
    
    echo "$app_name deployed"
done
```

### Backup All Databases

```bash
#!/bin/bash
# scripts/backup-all-dbs.sh

BACKUP_DIR="/backups/$(date +%Y%m%d)"
mkdir -p "$BACKUP_DIR"

for app_dir in apps/app-*/; do
    app_name=$(basename $app_dir)
    db_container="${app_name}-postgres"
    
    echo "Backing up $app_name database..."
    docker exec $db_container pg_dump -U postgres appdb | gzip > "$BACKUP_DIR/${app_name}.sql.gz"
done
```

### Health Check All

```bash
#!/bin/bash
# scripts/health-check-all.sh

for app_dir in apps/app-*/; do
    app_name=$(basename $app_dir)
    cd "$app_dir/docker"
    
    echo "Checking $app_name..."
    docker compose ps
    
    # Check health endpoints
    curl -f http://localhost:13333/health || echo "$app_name backend unhealthy"
done
```

---

## 📊 Resource Planning for 40 Apps

### Memory Estimation

```
Per PostgreSQL: ~2GB (with connections)
Per Backend: ~512MB
Per Frontend: ~256MB

Per App: ~2.75GB
40 Apps: ~110GB RAM needed

With limits:
Per PostgreSQL: ~1GB (limited)
Per Backend: ~256MB (limited)
Per Frontend: ~128MB (limited)

Per App: ~1.4GB
40 Apps: ~56GB RAM needed
```

### CPU Estimation

```
Per App: ~1 CPU core (with limits)
40 Apps: ~40 CPU cores needed

With limits (0.5 CPU per service):
Per App: ~1.5 CPU cores
40 Apps: ~60 CPU cores needed
```

**Recommendation**: 
- **64GB+ RAM** server
- **32+ CPU cores**
- **SSD storage** for databases

---

## 🎯 Recommended Structure (Final)

```
/opt/apps/                      # Or /home/apps/
├── infrastructure/
│   ├── docker-compose.yml      # Nginx, monitoring, logging
│   ├── nginx/
│   │   └── nginx.conf
│   └── monitoring/
│       └── prometheus.yml
│
├── apps/
│   ├── app-1/
│   │   ├── docker/
│   │   │   ├── docker-compose.yml
│   │   │   ├── Dockerfile.backend
│   │   │   └── Dockerfile.frontend
│   │   └── db/
│   │       ├── docker-compose.yml
│   │       ├── init.sql
│   │       └── seed.sql
│   │
│   └── [app-2 through app-40]
│
└── scripts/
    ├── deploy-all.sh
    ├── backup-all.sh
    ├── health-check-all.sh
    └── update-all.sh
```

---

## 🔄 Alternative: Docker Swarm / Kubernetes

For 40+ apps, consider orchestration:

### Docker Swarm (Easier)
- Built into Docker
- Service discovery
- Load balancing
- Rolling updates

### Kubernetes (More Powerful)
- Advanced scheduling
- Auto-scaling
- Self-healing
- Better for large scale

**When to use**:
- Need auto-scaling
- High availability requirements
- Complex deployments
- Multiple servers

---

## ✅ Final Recommendations

### For Your 40 Apps Setup:

1. **✅ Keep separate databases** - One PostgreSQL per app
2. **✅ Keep separate docker-compose files** - Per app
3. **✅ Add shared infrastructure**:
   - Reverse proxy (Nginx/Traefik)
   - Centralized logging
   - Monitoring (Prometheus/Grafana)
4. **✅ Set resource limits** - Prevent resource hogging
5. **✅ Use shared network** - Easier management
6. **✅ Create management scripts** - Automate common tasks
7. **✅ Consistent naming** - app-{n}-{service}
8. **✅ Document everything** - You'll thank yourself later

### Structure Template:

```bash
# Create structure for new app
mkdir -p apps/app-{n}/{docker,db}
cp -r template-app/* apps/app-{n}/
# Update ports, names, etc.
```

---

## 🚨 Common Pitfalls to Avoid

1. **❌ Don't share databases** - Security risk, data mixing
2. **❌ Don't skip resource limits** - One app can kill others
3. **❌ Don't expose all ports** - Use reverse proxy
4. **❌ Don't skip backups** - Automate them
5. **❌ Don't ignore monitoring** - You need visibility
6. **❌ Don't use default passwords** - Security risk

---

## 📚 Next Steps

1. **Set up shared infrastructure** (Nginx, monitoring)
2. **Create app template** - Standardize structure
3. **Write management scripts** - Automate operations
4. **Set resource limits** - Prevent issues
5. **Document naming conventions** - Consistency
6. **Plan backup strategy** - Data protection

---

**Summary**: Your current structure is good! Just add shared infrastructure and management scripts for scale.

