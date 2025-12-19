# Migration Guide: Testing New Docker Structure

## ⚠️ Important: Stop Existing Containers First

Yes, you **must** stop and remove the existing containers before testing the new structure. Here's why:

1. **Port Conflicts**: Containers are using the same ports (13333, 13000, 5433)
2. **Container Names**: New structure may use different naming conventions
3. **Volume Mounts**: Paths have changed, so old containers won't work with new configs
4. **Network Conflicts**: Different network configurations

## 🔄 Migration Steps

### Step 1: Stop and Remove Old Containers

```bash
# Navigate to the old docker directory (if you were running from there)
cd "/home/gmo021/hienthan/user management demo/docker"

# Stop and remove containers (if they were started with docker-compose)
docker compose down

# OR if started individually, stop them manually:
docker stop docker-backend-1 docker-frontend-1
docker rm docker-backend-1 docker-frontend-1

# Note: DO NOT remove the database container yet (user_mgmt_postgres)
# We'll handle it separately to preserve data
```

### Step 2: Verify Containers Are Stopped

```bash
docker ps -a | grep -E "docker-backend|docker-frontend|user_mgmt_postgres"
```

### Step 3: Test New Structure

```bash
# Start database (if not already running with new config)
cd "/home/gmo021/hienthan/user management demo/db"
docker compose up -d

# Start applications
cd "../docker"
docker compose up -d
```

### Step 4: Verify Everything Works

```bash
# Check container status
docker compose ps

# Check logs
docker compose logs -f

# Test endpoints
curl http://localhost:13333/health  # Backend
curl http://localhost:13000         # Frontend
```

## 🔍 Troubleshooting

If you encounter issues:

1. **Port already in use**: Make sure old containers are fully stopped
   ```bash
   docker ps -a
   docker rm -f <container_name>
   ```

2. **Database connection issues**: Verify database is running
   ```bash
   cd db
   docker compose ps
   ```

3. **Build errors**: Rebuild images
   ```bash
   cd docker
   docker compose build --no-cache
   docker compose up -d
   ```

## 💾 Data Preservation

- **Database data**: The database volume is preserved in `db/data/postgres/testdb/`
- **Application data**: No data loss (code is in separate repos)
- **Environment variables**: Preserved in `.env.docker` files

