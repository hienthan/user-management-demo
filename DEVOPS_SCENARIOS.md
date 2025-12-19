# Real-World DevOps Scenarios for Docker Projects

This document covers essential DevOps scenarios you'll encounter in production environments. Each scenario includes the problem, solution, and step-by-step commands.

---

## 📋 Table of Contents

1. [Container Health Monitoring & Recovery](#1-container-health-monitoring--recovery)
2. [Zero-Downtime Deployment](#2-zero-downtime-deployment)
3. [Database Backup & Restore](#3-database-backup--restore)
4. [Rolling Back a Failed Deployment](#4-rolling-back-a-failed-deployment)
5. [Scaling Services Under Load](#5-scaling-services-under-load)
6. [Security Updates & Patching](#6-security-updates--patching)
7. [Resource Limits & Monitoring](#7-resource-limits--monitoring)
8. [Log Management & Debugging](#8-log-management--debugging)
9. [Network Troubleshooting](#9-network-troubleshooting)
10. [Disaster Recovery](#10-disaster-recovery)
11. [CI/CD Pipeline Integration](#11-cicd-pipeline-integration)
12. [Multi-Environment Management](#12-multi-environment-management)

---

## 1. Container Health Monitoring & Recovery

### Scenario
A container becomes unhealthy or crashes repeatedly. You need to detect, diagnose, and recover automatically.

### What to Do

#### Step 1: Check Container Health Status
```bash
# Check all container health
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Health}}"

# Check specific service
cd docker
docker compose ps

# View health check logs
docker inspect <container_name> | grep -A 10 Health
```

#### Step 2: View Container Logs
```bash
# Real-time logs
docker compose logs -f <service_name>

# Last 100 lines
docker compose logs --tail=100 <service_name>

# Logs with timestamps
docker compose logs --timestamps -f <service_name>
```

#### Step 3: Restart Unhealthy Container
```bash
# Restart specific service
docker compose restart <service_name>

# Force recreate (picks up config changes)
docker compose up -d --force-recreate --no-deps <service_name>
```

#### Step 4: Set Up Automatic Restart Policy
```yaml
# In docker-compose.yml
services:
  backend:
    restart: unless-stopped  # or 'always'
    healthcheck:
      test: ["CMD-SHELL", "curl -f http://localhost:3333/health || exit 1"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 40s
```

#### Step 5: Monitor with Watchdog Script
```bash
#!/bin/bash
# health-monitor.sh
while true; do
  if ! docker compose ps | grep -q "healthy"; then
    echo "$(date): Unhealthy container detected, restarting..."
    docker compose restart
  fi
  sleep 60
done
```

---

## 2. Zero-Downtime Deployment

### Scenario
Deploy a new version of your application without interrupting service to users.

### What to Do

#### Step 1: Build New Image with Version Tag
```bash
# Build and tag new version
cd docker
docker compose build backend
docker tag docker-backend:latest docker-backend:v1.2.0

# Or use build args for versioning
docker build -t docker-backend:v1.2.0 \
  --build-arg VERSION=v1.2.0 \
  -f Dockerfile.backend \
  ../user-management-backend-main
```

#### Step 2: Use Blue-Green Deployment Strategy
```bash
# Start new container with different name/port
docker compose -f docker-compose.yml -f docker-compose.blue-green.yml up -d backend-green

# Test new version
curl http://localhost:13334/health  # Green on different port

# Switch traffic (update load balancer/nginx config)
# Then stop old version
docker compose stop backend-blue
```

#### Step 3: Rolling Update (Docker Swarm/Kubernetes)
```bash
# For Docker Swarm
docker service update --image docker-backend:v1.2.0 backend-service

# For Kubernetes
kubectl set image deployment/backend backend=docker-backend:v1.2.0
```

#### Step 4: Health Check Before Traffic Switch
```bash
# Wait for new container to be healthy
timeout 300 bash -c 'until docker inspect backend-green | grep -q "healthy"; do sleep 5; done'

# Verify functionality
./scripts/smoke-tests.sh http://localhost:13334
```

---

## 3. Database Backup & Restore

### Scenario
You need to backup your database regularly and restore it when needed (before major changes, disaster recovery, etc.).

### What to Do

#### Step 1: Create Backup Script
```bash
#!/bin/bash
# scripts/backup-db.sh

BACKUP_DIR="./backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
DB_CONTAINER="user_mgmt_postgres"
DB_NAME="testdb"
DB_USER="postgres"

mkdir -p "$BACKUP_DIR"

# Create backup
docker exec $DB_CONTAINER pg_dump -U $DB_USER $DB_NAME | gzip > "$BACKUP_DIR/backup_${TIMESTAMP}.sql.gz"

# Keep only last 7 days
find "$BACKUP_DIR" -name "backup_*.sql.gz" -mtime +7 -delete

echo "Backup created: backup_${TIMESTAMP}.sql.gz"
```

#### Step 2: Schedule Automated Backups (Cron)
```bash
# Add to crontab (crontab -e)
# Daily backup at 2 AM
0 2 * * * /path/to/project/scripts/backup-db.sh

# Or use docker container with cron
# Create Dockerfile.backup with pg_dump and cron
```

#### Step 3: Restore from Backup
```bash
# Stop application to prevent writes
cd docker
docker compose stop backend frontend

# Restore database
gunzip < backups/backup_20241219_020000.sql.gz | \
  docker exec -i user_mgmt_postgres psql -U postgres -d testdb

# Or restore to new database
docker exec -i user_mgmt_postgres psql -U postgres -c "CREATE DATABASE testdb_restored;"
gunzip < backups/backup_20241219_020000.sql.gz | \
  docker exec -i user_mgmt_postgres psql -U postgres -d testdb_restored

# Verify restore
docker exec user_mgmt_postgres psql -U postgres -d testdb -c "SELECT COUNT(*) FROM users;"

# Restart application
cd docker
docker compose start backend frontend
```

#### Step 4: Test Backup Integrity
```bash
# Verify backup file
gunzip -t backups/backup_20241219_020000.sql.gz

# Check backup contents
gunzip -c backups/backup_20241219_020000.sql.gz | head -20
```

---

## 4. Rolling Back a Failed Deployment

### Scenario
A new deployment causes issues (bugs, performance problems). You need to quickly roll back to the previous working version.

### What to Do

#### Step 1: Identify Current and Previous Versions
```bash
# List available image versions
docker images | grep docker-backend

# Check current running version
docker inspect docker-backend-1 | grep Image
```

#### Step 2: Quick Rollback (Using Image Tags)
```bash
# Stop current version
cd docker
docker compose stop backend

# Update docker-compose.yml to use previous image tag
# Or directly run with previous image
docker run -d \
  --name backend-rollback \
  --network docker_app_net \
  -p 13333:3333 \
  docker-backend:v1.1.0

# Or update compose file and restart
docker compose up -d backend
```

#### Step 3: Rollback with Git (If Using Version Control)
```bash
# Revert to previous commit
git log --oneline  # Find previous working commit
git checkout <previous-commit-hash> -- docker/docker-compose.yml

# Rebuild and restart
docker compose build backend
docker compose up -d backend
```

#### Step 4: Verify Rollback Success
```bash
# Check health
docker compose ps

# Test functionality
curl http://localhost:13333/health
./scripts/smoke-tests.sh

# Monitor logs
docker compose logs -f backend
```

---

## 5. Scaling Services Under Load

### Scenario
Your application is experiencing high traffic. You need to scale services horizontally to handle the load.

### What to Do

#### Step 1: Add Replicas in Docker Compose
```yaml
# docker-compose.yml
services:
  backend:
    deploy:
      replicas: 3  # Run 3 instances
    ports:
      - "13333-13335:3333"  # Map to different host ports
```

#### Step 2: Use Load Balancer (Nginx)
```nginx
# nginx/nginx.conf
upstream backend {
    least_conn;  # Load balancing method
    server backend-1:3333;
    server backend-2:3333;
    server backend-3:3333;
}

server {
    listen 80;
    location / {
        proxy_pass http://backend;
    }
}
```

#### Step 3: Scale with Docker Compose
```bash
# Scale backend to 3 instances
docker compose up -d --scale backend=3

# Check running instances
docker compose ps
```

#### Step 4: Monitor Resource Usage
```bash
# Check container resource usage
docker stats

# Check specific service
docker stats docker-backend-1 docker-backend-2 docker-backend-3
```

#### Step 5: Auto-Scaling (Advanced - Docker Swarm/Kubernetes)
```bash
# Docker Swarm
docker service scale backend-service=5

# Kubernetes HPA (Horizontal Pod Autoscaler)
kubectl autoscale deployment backend --cpu-percent=70 --min=2 --max=10
```

---

## 6. Security Updates & Patching

### Scenario
A security vulnerability is discovered in a base image or dependency. You need to update and redeploy immediately.

### What to Do

#### Step 1: Identify Vulnerabilities
```bash
# Scan images for vulnerabilities
docker scan docker-backend:latest

# Or use Trivy
trivy image docker-backend:latest
```

#### Step 2: Update Base Images
```dockerfile
# Dockerfile.backend
# Update from vulnerable version
FROM node:20-alpine  # Update to latest 20.x

# Update packages in image
RUN apk update && apk upgrade
```

#### Step 3: Rebuild and Test
```bash
# Rebuild with no cache to get latest base image
cd docker
docker compose build --no-cache backend

# Test new image
docker compose up -d backend
docker compose logs -f backend
```

#### Step 4: Update Application Dependencies
```bash
# In backend directory
cd ../user-management-backend-main
npm audit
npm audit fix
npm update

# Rebuild image
cd ../docker
docker compose build backend
```

#### Step 5: Deploy Security Update
```bash
# Tag as security patch
docker tag docker-backend:latest docker-backend:security-patch-$(date +%Y%m%d)

# Deploy with zero downtime (see scenario #2)
docker compose up -d backend
```

---

## 7. Resource Limits & Monitoring

### Scenario
Containers are consuming too much CPU/memory, affecting other services. You need to set limits and monitor usage.

### What to Do

#### Step 1: Set Resource Limits in Docker Compose
```yaml
# docker-compose.yml
services:
  backend:
    deploy:
      resources:
        limits:
          cpus: '2.0'
          memory: 2G
        reservations:
          cpus: '0.5'
          memory: 512M
```

#### Step 2: Monitor Resource Usage
```bash
# Real-time stats
docker stats

# Specific containers
docker stats docker-backend-1 docker-frontend-1

# Export metrics (for Prometheus/Grafana)
docker stats --format "table {{.Container}}\t{{.CPUPerc}}\t{{.MemUsage}}"
```

#### Step 3: Set Up Alerts
```bash
#!/bin/bash
# scripts/monitor-resources.sh

THRESHOLD_CPU=80
THRESHOLD_MEM=80

while true; do
  CPU=$(docker stats --no-stream --format "{{.CPUPerc}}" docker-backend-1 | sed 's/%//')
  MEM=$(docker stats --no-stream --format "{{.MemPerc}}" docker-backend-1 | sed 's/%//')
  
  if (( $(echo "$CPU > $THRESHOLD_CPU" | bc -l) )); then
    echo "ALERT: CPU usage at ${CPU}%"
    # Send alert (email, Slack, etc.)
  fi
  
  if (( $(echo "$MEM > $THRESHOLD_MEM" | bc -l) )); then
    echo "ALERT: Memory usage at ${MEM}%"
  fi
  
  sleep 60
done
```

#### Step 4: Optimize Resource Usage
```bash
# Identify resource-heavy containers
docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}"

# Profile application
docker exec docker-backend-1 node --prof app.js
```

---

## 8. Log Management & Debugging

### Scenario
Application is failing, and you need to collect, analyze, and search through logs to diagnose the issue.

### What to Do

#### Step 1: Centralized Log Collection
```yaml
# docker-compose.yml
services:
  backend:
    logging:
      driver: "json-file"
      options:
        max-size: "10m"
        max-file: "3"
        labels: "production"
```

#### Step 2: Aggregate Logs
```bash
# View all service logs
docker compose logs

# Follow logs with timestamps
docker compose logs -f --timestamps

# Filter logs
docker compose logs backend | grep ERROR
docker compose logs --since 30m backend
docker compose logs --tail=100 backend
```

#### Step 3: Export Logs for Analysis
```bash
# Export logs to file
docker compose logs --no-color > logs/application-$(date +%Y%m%d).log

# Export specific service
docker compose logs backend > logs/backend-$(date +%Y%m%d).log

# Compress old logs
gzip logs/*.log
```

#### Step 4: Use Log Aggregation Tools
```yaml
# Add ELK stack or similar
services:
  elasticsearch:
    image: docker.elastic.co/elasticsearch/elasticsearch:8.11.0
  logstash:
    image: docker.elastic.co/logstash/logstash:8.11.0
  kibana:
    image: docker.elastic.co/kibana/kibana:8.11.0
```

#### Step 5: Debug Container Issues
```bash
# Execute shell in running container
docker compose exec backend sh

# Check environment variables
docker compose exec backend env

# Check file system
docker compose exec backend ls -la /app

# Check network connectivity
docker compose exec backend ping postgres
```

---

## 9. Network Troubleshooting

### Scenario
Services can't communicate with each other or external services. Network connectivity issues need diagnosis.

### What to Do

#### Step 1: Check Network Configuration
```bash
# List networks
docker network ls

# Inspect network
docker network inspect docker_app_net

# Check container network
docker inspect docker-backend-1 | grep -A 20 NetworkSettings
```

#### Step 2: Test Container-to-Container Communication
```bash
# Test from backend to database
docker compose exec backend ping user_mgmt_postgres

# Test HTTP connectivity
docker compose exec backend wget -O- http://frontend:3000

# Test database connection
docker compose exec backend psql -h host.docker.internal -p 5433 -U postgres -d testdb
```

#### Step 3: Check Port Mapping
```bash
# Verify ports are exposed
docker port docker-backend-1

# Test from host
curl http://localhost:13333/health
telnet localhost 13333

# Check if port is in use
netstat -tuln | grep 13333
lsof -i :13333
```

#### Step 4: Fix Network Issues
```bash
# Recreate network
docker network rm docker_app_net
docker compose up -d

# Connect container to network manually
docker network connect docker_app_net docker-backend-1

# Check DNS resolution
docker compose exec backend nslookup frontend
```

---

## 10. Disaster Recovery

### Scenario
Complete system failure. You need to restore everything from backups on a new server.

### What to Do

#### Step 1: Document Recovery Procedure
```bash
# Create recovery checklist
cat > RECOVERY_CHECKLIST.md <<EOF
1. Install Docker and Docker Compose
2. Clone infrastructure repository
3. Restore database backup
4. Restore application code
5. Restore environment variables
6. Start services
7. Verify functionality
EOF
```

#### Step 2: Backup Everything Regularly
```bash
#!/bin/bash
# scripts/full-backup.sh

BACKUP_DIR="./backups/full-$(date +%Y%m%d)"
mkdir -p "$BACKUP_DIR"

# Backup database
./scripts/backup-db.sh

# Backup docker-compose files
cp -r docker "$BACKUP_DIR/"
cp -r db "$BACKUP_DIR/"

# Backup environment files (encrypted)
tar -czf "$BACKUP_DIR/env-files.tar.gz" \
  user-management-backend-main/.env.docker \
  user-management-frontend/.env.docker

# Backup to remote storage
rsync -av "$BACKUP_DIR" user@backup-server:/backups/
```

#### Step 3: Restore on New Server
```bash
# 1. Install prerequisites
sudo apt update
sudo apt install docker.io docker-compose

# 2. Clone repository
git clone <repo-url> user-management-demo
cd user-management-demo

# 3. Restore database
gunzip < backups/backup_20241219.sql.gz | \
  docker exec -i user_mgmt_postgres psql -U postgres -d testdb

# 4. Restore environment files
tar -xzf backups/env-files.tar.gz

# 5. Start services
cd db && docker compose up -d
cd ../docker && docker compose up -d

# 6. Verify
curl http://localhost:13333/health
```

#### Step 4: Test Recovery Procedure
```bash
# Regularly test recovery in staging environment
# Document recovery time (RTO - Recovery Time Objective)
# Document data loss window (RPO - Recovery Point Objective)
```

---

## 11. CI/CD Pipeline Integration

### Scenario
Automate building, testing, and deploying your Docker application using CI/CD pipelines.

### What to Do

#### Step 1: Create GitHub Actions Workflow
```yaml
# .github/workflows/docker-build.yml
name: Build and Deploy

on:
  push:
    branches: [main]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Build Docker images
        run: |
          cd docker
          docker compose build
      
      - name: Run tests
        run: |
          cd docker
          docker compose up -d
          docker compose exec -T backend npm test
      
      - name: Push to registry
        run: |
          docker tag docker-backend:latest registry.example.com/backend:${{ github.sha }}
          docker push registry.example.com/backend:${{ github.sha }}
```

#### Step 2: Multi-Stage Dockerfile for Production
```dockerfile
# Dockerfile.backend.prod
FROM node:20-alpine AS builder
WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production

FROM node:20-alpine AS runtime
WORKDIR /app
COPY --from=builder /app/node_modules ./node_modules
COPY . .
CMD ["node", "server.js"]
```

#### Step 3: Automated Testing in Pipeline
```bash
# scripts/ci-test.sh
#!/bin/bash
set -e

cd docker
docker compose up -d
sleep 10

# Run tests
docker compose exec -T backend npm test
docker compose exec -T frontend pnpm test

# Integration tests
curl -f http://localhost:13333/health || exit 1

docker compose down
```

#### Step 4: Deployment Automation
```bash
# scripts/deploy.sh
#!/bin/bash
VERSION=$1
ENVIRONMENT=${2:-staging}

# Build and tag
docker compose -f docker-compose.yml -f docker-compose.${ENVIRONMENT}.yml build
docker tag docker-backend:latest docker-backend:${VERSION}

# Deploy
docker compose -f docker-compose.yml -f docker-compose.${ENVIRONMENT}.yml up -d

# Health check
./scripts/health-check.sh
```

---

## 12. Multi-Environment Management

### Scenario
Manage different configurations for development, staging, and production environments.

### What to Do

#### Step 1: Environment-Specific Compose Files
```yaml
# docker-compose.prod.yml
services:
  backend:
    image: registry.example.com/backend:${VERSION}
    environment:
      NODE_ENV: production
    deploy:
      resources:
        limits:
          cpus: '2'
          memory: 2G
    restart: always
```

#### Step 2: Use Environment Variables
```bash
# .env.production
NODE_ENV=production
DB_HOST=prod-db.example.com
LOG_LEVEL=warn

# .env.staging
NODE_ENV=staging
DB_HOST=staging-db.example.com
LOG_LEVEL=info
```

#### Step 3: Deploy to Different Environments
```bash
# Development
docker compose -f docker-compose.yml up -d

# Staging
docker compose -f docker-compose.yml -f docker-compose.staging.yml up -d

# Production
docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d
```

#### Step 4: Environment-Specific Scripts
```bash
#!/bin/bash
# scripts/deploy-env.sh
ENV=$1

case $ENV in
  dev)
    docker compose up -d
    ;;
  staging)
    docker compose -f docker-compose.yml -f docker-compose.staging.yml up -d
    ;;
  prod)
    docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d
    ;;
esac
```

---

## 📚 Additional Resources

- **Monitoring**: Prometheus + Grafana
- **Logging**: ELK Stack (Elasticsearch, Logstash, Kibana)
- **Container Orchestration**: Docker Swarm, Kubernetes
- **Security Scanning**: Trivy, Snyk, Docker Scout
- **CI/CD**: GitHub Actions, GitLab CI, Jenkins

---

## ✅ Best Practices Summary

1. **Always use health checks** in docker-compose.yml
2. **Tag your images** with versions for easy rollback
3. **Automate backups** and test restore procedures
4. **Monitor resources** and set appropriate limits
5. **Use separate compose files** for different environments
6. **Implement logging** and log rotation
7. **Scan for vulnerabilities** regularly
8. **Document everything** - recovery procedures, runbooks
9. **Test disaster recovery** in staging regularly
10. **Automate deployments** through CI/CD pipelines

