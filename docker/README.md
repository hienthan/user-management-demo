# Docker Configuration - Overview

> **📖 This is Docker-specific documentation.** For project overview, see [../README.md](../README.md)

This directory contains all Docker-related configuration files for the application.

---

## 📁 Files in This Directory

| File | Purpose | When to Read |
|------|---------|--------------|
| `docker-compose.yml` | Main compose file for app services | Configuration reference |
| `Dockerfile.backend` | Backend image definition | Building backend |
| `Dockerfile.frontend` | Frontend image definition | Building frontend |
| `QUICK_REFERENCE.md` | ⭐ **Quick commands & fixes** | **Use this most often** |
| `BUILD_GUIDE.md` | Building & troubleshooting | When builds fail |
| `DOCKER_NOTES.md` | Comprehensive Docker guide | Learning Docker |
| `DOCKERFILE_PATH_NOTES.md` | Understanding Dockerfile paths | Path errors |
| `wait-for-db.sh` | Database readiness script | Internal use |

---

## 🚀 Quick Start

```bash
# Build and start
docker compose build
docker compose up -d

# View logs
docker compose logs -f

# Stop
docker compose down
```

---

## 📚 Documentation Guide

**Need help?** Check these in order:

1. **[QUICK_REFERENCE.md](QUICK_REFERENCE.md)** ⭐ - Quick fixes & commands
2. **[BUILD_GUIDE.md](BUILD_GUIDE.md)** - Build issues
3. **[DOCKER_NOTES.md](DOCKER_NOTES.md)** - Detailed concepts
4. **[DOCKERFILE_PATH_NOTES.md](DOCKERFILE_PATH_NOTES.md)** - Path issues

---

## 🔧 Common Tasks

### Build Containers
```bash
docker compose build
# Or specific service
docker compose build frontend
```

### Start Services
```bash
docker compose up -d
```

### View Logs
```bash
docker compose logs -f
docker compose logs -f backend
```

### Restart Service
```bash
docker compose restart backend
```

### Rebuild After Changes
```bash
docker compose build --no-cache
docker compose up -d
```

---

## 📖 More Information

- **Project Overview**: [../README.md](../README.md)
- **Quick Setup**: [../QUICK_START.md](../QUICK_START.md)
- **All Documentation**: [../DOCUMENTATION_INDEX.md](../DOCUMENTATION_INDEX.md)

---

**Tip**: Bookmark [QUICK_REFERENCE.md](QUICK_REFERENCE.md) - you'll use it most!
