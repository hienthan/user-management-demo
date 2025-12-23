# Docker Quick Reference Card

## 🚀 Common Commands

```bash
# Start services
cd docker/
docker compose up -d

# View logs with timestamps
docker compose logs --timestamps -f service_name

# Restart service
docker compose restart service_name

# Recreate (picks up new env vars)
docker compose up -d --force-recreate --no-deps service_name

# Check status
docker compose ps

# Execute command in container
docker compose exec service_name sh
```

## 🔧 Common Fixes

| Problem | Solution |
|---------|----------|
| `undefined network app_net` | Add `networks:` section at bottom of compose file |
| Can't connect to DB (separate compose) | Use `DB_HOST=host.docker.internal` not `postgres` |
| Old env vars still used | Use `--force-recreate` not `restart` |
| Frontend can't connect to backend | Check CORS includes `localhost:13000` |
| `syntax error` in shell script | Fix line endings: `perl -pi -e 's/\r$//' script.sh` |
| `Invalid regex flags` | Update Dockerfile to `node:20-alpine` |

## 📍 Our Ports

- **Backend**: `http://localhost:13333`
- **Frontend**: `http://localhost:13000`
- **Database**: `localhost:5433`

## 🔑 Key Files

- `docker/docker-compose.yml` - App services
- `db/docker-compose.yml` - Database (NOT docker/db/)
- `user-management-backend-main/.env.docker` - Backend env
- `user-management-frontend/.env.docker` - Frontend env

## ⚠️ Critical Rules

1. **Always define networks** you reference
2. **Separate compose** = use `host.docker.internal`, not service name
3. **CORS** must include frontend origin
4. **SSR vs Browser** need different API URLs
5. **Recreate** containers when env vars change

Most important points:
1. Always define networks you reference in services
2. Separate compose files = use host.docker.internal, not service names
3. CORS must include the frontend origin (including Docker port)
4. SSR vs browser need different API URLs
5. Use --force-recreate when env vars change (not just restart)
6. Node.js 20+ required for modern dependencies
7. Fix line endings (LF) for shell scripts