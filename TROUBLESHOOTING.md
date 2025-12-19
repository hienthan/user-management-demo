# Troubleshooting Guide

**Quick fixes for common issues.** If not here, check [docker/QUICK_REFERENCE.md](docker/QUICK_REFERENCE.md)

---

## 🔴 CORS Errors

**Symptom**: Frontend can't connect to backend, CORS error in browser console

**Solution**:
```bash
# 1. Restart backend to reload CORS config
cd docker
docker compose restart backend

# 2. Verify CORS config includes your frontend URL
# Check: user-management-backend-main/config/cors.ts
# Should include: http://localhost:13000

# 3. Check browser console for exact error
# Common: Origin mismatch or missing headers
```

**Still not working?**
- Check backend logs: `docker compose logs backend`
- Verify frontend URL matches CORS config
- Try `http://127.0.0.1:13000` instead of `http://localhost:13000`

---

## 🔴 Port Already in Use

**Symptom**: `Error: bind: address already in use`

**Solution**:
```bash
# Find what's using the port
sudo lsof -i :13333  # Backend
sudo lsof -i :13000  # Frontend
sudo lsof -i :5433   # Database

# Stop old containers
cd docker
docker compose down

# Or kill specific process
kill -9 <PID>
```

---

## 🔴 Dockerfile Not Found

**Symptom**: `failed to read dockerfile: no such file or directory`

**Solution**: See [docker/DOCKERFILE_PATH_NOTES.md](docker/DOCKERFILE_PATH_NOTES.md)

**Quick fix**: Verify dockerfile path in `docker-compose.yml`:
```yaml
build:
  context: ../user-management-frontend
  dockerfile: ../docker/Dockerfile.frontend  # Path from context!
```

---

## 🔴 Build Fails (Network Issues)

**Symptom**: `npm install` or `pnpm install` fails with network errors

**Solution**:
```bash
# Build without cache
docker compose build --no-cache frontend

# Check Docker network
docker network ls

# Try again
docker compose build frontend
```

---

## 🔴 Container Keeps Restarting

**Symptom**: Container status shows "Restarting" repeatedly

**Solution**:
```bash
# Check logs for errors
docker compose logs backend

# Check health status
docker compose ps

# Restart with fresh start
docker compose down
docker compose up -d
```

---

## 🔴 Database Connection Failed

**Symptom**: Backend can't connect to database

**Solution**:
```bash
# 1. Check database is running
cd db
docker compose ps

# 2. Check database logs
docker compose logs postgres

# 3. Test connection
docker exec user_mgmt_postgres pg_isready -U postgres

# 4. Verify backend env vars
# Check: user-management-backend-main/.env.docker
# DB_HOST should be: host.docker.internal (or 172.17.0.1 on Linux)
# DB_PORT should be: 5433
```

---

## 🔴 Environment Variables Not Working

**Symptom**: Changes to `.env.docker` not taking effect

**Solution**:
```bash
# Recreate container (not just restart!)
docker compose up -d --force-recreate backend

# Or stop and start
docker compose stop backend
docker compose up -d backend
```

---

## 🔴 Frontend Can't Reach Backend

**Symptom**: Frontend shows connection error

**Solution**:
```bash
# 1. Check backend is running
docker compose ps

# 2. Test backend directly
curl http://localhost:13333/health

# 3. Check frontend env vars
# Check: user-management-frontend/.env.docker
# NUXT_PUBLIC_API_BASE_URL should be: http://localhost:13333/api

# 4. Check CORS (see CORS Errors above)
```

---

## 🔴 "No such file or directory" in Container

**Symptom**: Script or file not found inside container

**Solution**:
```bash
# Check file exists in container
docker compose exec backend ls -la /app

# Verify volume mounts in docker-compose.yml
# Check paths are correct (relative to docker-compose.yml location)
```

---

## 📚 More Help

- **Quick Reference**: [docker/QUICK_REFERENCE.md](docker/QUICK_REFERENCE.md)
- **Build Issues**: [docker/BUILD_GUIDE.md](docker/BUILD_GUIDE.md)
- **All Scenarios**: [DEVOPS_SCENARIOS.md](DEVOPS_SCENARIOS.md)

---

**Still stuck?** Check container logs first:
```bash
docker compose logs -f <service_name>
```

