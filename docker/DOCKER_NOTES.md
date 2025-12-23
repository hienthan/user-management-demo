# Docker Configuration - Complete Summary & Notes

## 📋 Table of Contents
1. [Docker Compose Structure](#docker-compose-structure)
2. [Common Mistakes & Fixes](#common-mistakes--fixes)
3. [Network Configuration](#network-configuration)
4. [Environment Variables](#environment-variables)
5. [Port Mapping](#port-mapping)
6. [CORS Configuration](#cors-configuration)
7. [Node.js Version Compatibility](#nodejs-version-compatibility)
8. [File Line Endings](#file-line-endings)
9. [Useful Commands](#useful-commands)

---

## 🏗️ Docker Compose Structure

### Standard Structure
```yaml
services:
  service_name:
    build:
      context: ../path/to/app
    env_file:
      - ../path/to/.env.docker
    volumes:
      - ../path/to/app:/app
      - /app/node_modules  # Preserve container's node_modules
    ports:
      - "host_port:container_port"
    networks:
      - network_name
    depends_on:
      - other_service

# ⚠️ CRITICAL: Always define networks you reference!
networks:
  network_name:
    driver: bridge
```

### Key Concepts
- **Service**: A container you want to run (e.g., `backend`, `frontend`, `postgres`)
- **Network**: Virtual network allowing containers to communicate by service name
- **Volume**: Persists data or shares files between host and container
- **depends_on**: Ensures services start in order (but doesn't wait for "ready")

---

## ❌ Common Mistakes & Fixes

### 1. Missing Network Definition
**Error**: `service "frontend" refers to undefined network app_net: invalid compose project`

**Fix**: Always define networks at the bottom of `docker-compose.yml`:
```yaml
networks:
  app_net:
    driver: bridge
```

### 2. Wrong Database Host for Separate Compose Files
**Problem**: Database runs in separate `docker-compose.yml`, so you can't use service name `postgres`

**Solution**: Use Docker host gateway:
- **Linux**: `DB_HOST=172.17.0.1` or `DB_HOST=host.docker.internal`
- **Mac/Windows**: `DB_HOST=host.docker.internal`
- **Port**: Use the **exposed port** on host (e.g., `5433`), not container port (`5432`)

**In docker-compose.yml**:
```yaml
extra_hosts:
  - "host.docker.internal:host-gateway"  # Allows container to reach host
```

### 3. Environment Variables Not Loading
**Problem**: Container still uses old env values after updating `.env.docker`

**Fix**: Recreate container (not just restart):
```bash
docker compose up -d --force-recreate --no-deps service_name
```

### 4. Wrong Port in Frontend Configuration
**Problem**: Frontend tries to connect to `localhost:3333` but backend is on `13333`

**Fix**: 
- Update `nuxt.config.ts` default to `13333`
- Set `NUXT_PUBLIC_API_BASE_URL=http://localhost:13333/api` in `.env.docker`
- Handle SSR vs browser requests differently (see below)

---

## 🌐 Network Configuration

### Separate Docker Compose Files
When database runs in separate `docker-compose.yml`:

**Database compose** (`db/docker-compose.yml`):
- Exposes port `5433:5432` (host:container)
- Runs independently
- Data stored in `db/data/` (relative to docker-compose.yml location)

**App compose** (`docker/docker-compose.yml`):
- Services on `app_net` network
- **Cannot** use `postgres` service name
- **Must** use `host.docker.internal:5433` or `172.17.0.1:5433`

### Container-to-Container Communication
When services are in the **same** `docker-compose.yml`:
- Use service name: `http://backend:3333`
- Works automatically on same network

---

## 🔐 Environment Variables

### Backend `.env.docker`
```bash
# Application
NODE_ENV=development
PORT=3333
HOST=0.0.0.0
APP_KEY=your-secret-key-here

# Database (separate compose)
DB_HOST=host.docker.internal  # or 172.17.0.1 on Linux
DB_PORT=5433                   # Exposed port on host
DB_USER=postgres
DB_PASSWORD=postgres
DB_DATABASE=testdb
```

### Frontend `.env.docker`
```bash
# Nuxt uses NUXT_PUBLIC_* prefix for public runtime config
NUXT_PUBLIC_API_BASE_URL=http://localhost:13333/api
```

### Important Notes:
- **Nuxt**: Only `NUXT_PUBLIC_*` variables are available in browser
- **AdonisJS**: All variables from `.env.docker` are loaded
- **Override**: Environment variables override `nuxt.config.ts` defaults

---

## 🔌 Port Mapping

### Format: `"host_port:container_port"`

### Our Setup:
- **Backend**: `13333:3333` → Access at `http://localhost:13333`
- **Frontend**: `13000:3000` → Access at `http://localhost:13000`
- **Database**: `5433:5432` → Connect on port `5433`

### Why Different Ports?
- Avoid conflicts with local services
- Clear separation between Docker and local development
- Easy to identify which services are containerized

---

## 🌍 CORS Configuration

### Backend CORS (`config/cors.ts`)
**CRITICAL**: Must include frontend origin!

```typescript
origin: [
  'http://localhost:3000',   // Local dev (no Docker)
  'http://localhost:13000',  // Docker: frontend port 3000 → host 13000
]
```

### Frontend API Configuration
**Problem**: SSR (server-side) and browser (client-side) need different URLs

**Solution**: Detect where code is running:
```typescript
// In useApi.ts
const apiBaseUrl = import.meta.server
  ? 'http://backend:3333/api'  // SSR: Docker service name
  : 'http://localhost:13333/api' // Browser: exposed port
```

---

## 📦 Node.js Version Compatibility

### Problem: Regex `v` Flag Error
**Error**: `SyntaxError: Invalid regular expression flags`

**Cause**: Some dependencies require Node.js 20.10.0+ for regex `v` flag

**Fix**: Update Dockerfile:
```dockerfile
FROM node:20-alpine  # Not node:18-alpine
```

### Always Check:
- Node version in `Dockerfile`
- Node version required by dependencies
- Use `node:20-alpine` for modern projects

---

## 📝 File Line Endings

### Problem: Shell Script Syntax Errors
**Error**: `syntax error: unexpected end of file (expecting "do")`

**Cause**: Windows line endings (CRLF) in shell scripts

**Fix**: Convert to Unix line endings (LF):
```bash
# Fix line endings
perl -pi -e 's/\r$//' wait-for-db.sh

# Or use dos2unix
dos2unix wait-for-db.sh

# Make executable
chmod +x wait-for-db.sh
```

### Best Practice:
- Use `.gitattributes` to enforce LF line endings
- Configure your editor to use LF for shell scripts

---

## 🛠️ Useful Commands

### View Logs with Timestamps
```bash
cd docker/
docker compose logs --timestamps -f service_name
docker compose logs --timestamps -f  # All services
```

### Restart Services
```bash
# Simple restart (keeps env vars from when container started)
docker compose restart service_name

# Recreate (picks up new env vars)
docker compose up -d --force-recreate --no-deps service_name

# Rebuild and recreate
docker compose build service_name
docker compose up -d --force-recreate service_name
```

### Check Container Status
```bash
docker compose ps
docker compose ps service_name
```

### Execute Commands in Container
```bash
docker compose exec service_name sh
docker compose exec backend env | grep DB_HOST
docker compose exec backend pg_isready -h host.docker.internal -p 5433 -U postgres
```

### View Container Logs
```bash
# Last 100 lines
docker compose logs --tail=100 service_name

# Since 10 minutes ago
docker compose logs --since 10m service_name

# Follow logs
docker compose logs -f service_name
```

### Stop/Start All Services
```bash
docker compose down      # Stop and remove containers
docker compose up -d     # Start in background
docker compose stop      # Stop but keep containers
docker compose start     # Start existing containers
```

---

## 🎯 Quick Reference: Our Setup

### Project Structure
```
user management demo/
├── docker/
│   ├── docker-compose.yml      # App services (backend + frontend)
│   └── db/
│       └── docker-compose.yml   # Database (separate)
├── user-management-backend-main/
│   ├── Dockerfile
│   ├── .env.docker
│   └── wait-for-db.sh
└── user-management-frontend/
    ├── Dockerfile
    └── .env.docker
```

### Ports
- **Backend**: `http://localhost:13333`
- **Frontend**: `http://localhost:13000`
- **Database**: `localhost:5433`

### Networks
- **App network**: `app_net` (bridge driver)
- **Database**: Separate compose, accessed via `host.docker.internal`

### Environment Files
- Backend: `user-management-backend-main/.env.docker`
- Frontend: `user-management-frontend/.env.docker`

---

## ✅ Checklist for New Docker Setup

- [ ] Define all networks referenced in services
- [ ] Set correct database host (use `host.docker.internal` for separate compose)
- [ ] Use correct ports (exposed port on host, not container port)
- [ ] Configure CORS to include frontend origin
- [ ] Handle SSR vs browser API URLs differently
- [ ] Use Node.js 20+ for modern dependencies
- [ ] Fix line endings in shell scripts (LF, not CRLF)
- [ ] Create `.env.docker` files with correct values
- [ ] Add `extra_hosts` for host gateway access
- [ ] Test connection from container: `docker compose exec backend pg_isready -h host.docker.internal -p 5433 -U postgres`

---

## 📚 Key Takeaways

1. **Always define networks** you reference in services
2. **Separate compose files** = use `host.docker.internal`, not service names
3. **Port mapping**: Use exposed port on host, not container port
4. **CORS**: Must include frontend origin (including Docker port)
5. **SSR vs Browser**: Different API URLs needed
6. **Node.js 20+**: Required for modern regex features
7. **Line endings**: Use LF for shell scripts
8. **Recreate, don't restart**: When env vars change

---

## 🔍 Debugging Tips

1. **Check if service is running**: `docker compose ps`
2. **View logs**: `docker compose logs -f service_name`
3. **Test database connection**: `docker compose exec backend pg_isready -h host.docker.internal -p 5433 -U postgres`
4. **Check env vars**: `docker compose exec service_name env | grep VARIABLE`
5. **Verify file contents**: `docker compose exec service_name cat /path/to/file`
6. **Network inspection**: `docker network inspect docker_app_net`

---

*Last updated: 2025-12-17*
*Project: User Management Demo*

