# Quick Start Guide

## 🚀 Testing the New Structure

### Option 1: Use the Migration Script (Recommended)

```bash
cd "/home/gmo021/hienthan/user management demo"
./scripts/migrate-containers.sh
```

This script will:
- Stop old containers safely
- Start database with new configuration
- Start applications with new structure
- Verify everything is working

### Option 2: Manual Migration

```bash
# 1. Stop old containers
cd docker
docker compose down

# 2. Start database
cd ../db
docker compose up -d

# 3. Start applications
cd ../docker
docker compose build  # Rebuild with new Dockerfile locations
docker compose up -d

# 4. Verify
docker compose ps
curl http://localhost:13333/health
curl http://localhost:13000
```

## ⚠️ Important Notes

1. **Yes, you MUST stop old containers first** - They use the same ports and will conflict
2. **Database data is preserved** - Your data in `db/data/` will remain intact
3. **Environment variables** - Make sure `.env.docker` files are in place
4. **Dockerfile paths** - If you get build errors, the dockerfile path might need adjustment

## 🔧 Troubleshooting

### Build Error: "dockerfile not found"
If you get this error, the dockerfile path might need to be absolute:
```yaml
dockerfile: /home/gmo021/hienthan/user management demo/docker/Dockerfile.backend
```

### Port Already in Use
```bash
# Find what's using the port
sudo lsof -i :13333
sudo lsof -i :13000

# Kill the process or remove the container
docker rm -f <container_name>
```

### Database Connection Issues
```bash
# Check database is running
cd db
docker compose ps

# Check database logs
docker compose logs postgres

# Test connection
docker exec user_mgmt_postgres pg_isready -U postgres
```

