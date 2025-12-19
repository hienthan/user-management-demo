# Docker Build Guide

## Build Order

Yes, you're correct! The build order should be:

```bash
# 1. Build frontend first
docker compose build frontend

# 2. Build backend second
docker compose build backend

# 3. Start all services
docker compose up -d
```

Or build both at once:
```bash
# Build all services
docker compose build

# Start all services
docker compose up -d
```

## Why This Order?

- **Frontend** doesn't depend on backend for building (only for runtime)
- **Backend** might have dependencies that take longer
- Building separately helps identify issues faster
- You can test frontend independently if backend has issues

## Common Build Issues & Fixes

### Issue 1: Network Timeout (pnpm/corepack)

**Problem**: `corepack prepare pnpm@latest` fails with network error

**Solution**: Use `npm install -g pnpm` instead (already fixed in Dockerfile.frontend)

**Alternative**: Use a specific pnpm version:
```dockerfile
RUN npm install -g pnpm@8.15.0
```

### Issue 2: npm Registry Access

**Problem**: npm install fails due to network/registry issues

**Solution**: 
- Check internet connectivity in Docker
- Use npm registry mirror if needed:
```dockerfile
RUN npm config set registry https://registry.npmjs.org/
```

### Issue 3: Build Cache Issues

**Problem**: Old cached layers causing build failures

**Solution**: Build without cache:
```bash
docker compose build --no-cache frontend
docker compose build --no-cache backend
```

## Backend Dockerfile Analysis

The backend Dockerfile uses:
- ✅ `npm install` - Standard, reliable
- ✅ `postgresql-client` - System package, reliable
- ✅ No network-dependent package manager setup

**Backend should NOT have the same issue** because:
1. npm comes with Node.js image (no download needed)
2. Only installs system packages via apk (Alpine package manager)
3. No corepack or external package manager setup

## Verification Steps

After building, verify:

```bash
# Check images were built
docker images | grep docker-backend
docker images | grep docker-frontend

# Check containers are running
docker compose ps

# Check logs
docker compose logs frontend
docker compose logs backend

# Test endpoints
curl http://localhost:13333/health  # Backend
curl http://localhost:13000         # Frontend
```

## Quick Build Commands

```bash
# Full rebuild (no cache)
docker compose build --no-cache
docker compose up -d

# Rebuild specific service
docker compose build --no-cache frontend
docker compose up -d frontend

# Rebuild and restart
docker compose up -d --build frontend

# View build progress
docker compose build --progress=plain frontend
```

