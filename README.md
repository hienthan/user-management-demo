# User Management Demo - Infrastructure Repository

> **📖 Start Here!** This is your main entry point. Read this first, then follow the documentation guide below.

This repository contains the Docker infrastructure configuration for the User Management Demo project. The backend and frontend applications are maintained in separate Git repositories.

---

## 🚀 Quick Start (First Time Setup)

**New to this project?** Follow these steps in order:

1. **[QUICK_START.md](QUICK_START.md)** - Get up and running in 5 minutes
2. **[MIGRATION_GUIDE.md](MIGRATION_GUIDE.md)** - If migrating from old structure
3. **[docker/BUILD_GUIDE.md](docker/BUILD_GUIDE.md)** - Building and troubleshooting

---

## 📚 Documentation Guide

**Don't know where to start?** Use this guide based on what you need:

### 🎯 I Want To...

| I Want To... | Read This | Location |
|-------------|-----------|----------|
| **Get started quickly** | [QUICK_START.md](QUICK_START.md) | Root |
| **Understand the project structure** | This README (below) | Root |
| **Fix a specific Docker issue** | [docker/QUICK_REFERENCE.md](docker/QUICK_REFERENCE.md) | docker/ |
| **Learn Docker concepts** | [docker/DOCKER_NOTES.md](docker/DOCKER_NOTES.md) | docker/ |
| **Build/rebuild containers** | [docker/BUILD_GUIDE.md](docker/BUILD_GUIDE.md) | docker/ |
| **Fix Dockerfile path issues** | [docker/DOCKERFILE_PATH_NOTES.md](docker/DOCKERFILE_PATH_NOTES.md) | docker/ |
| **Migrate from old structure** | [MIGRATION_GUIDE.md](MIGRATION_GUIDE.md) | Root |
| **Handle production scenarios** | [DEVOPS_SCENARIOS.md](DEVOPS_SCENARIOS.md) | Root |

### 📖 Documentation Structure

```
README.md (you are here)
├── QUICK_START.md              # ⭐ Start here for first-time setup
├── MIGRATION_GUIDE.md          # Migrating from old structure
├── DEVOPS_SCENARIOS.md         # Real-world production scenarios
│
└── docker/
    ├── BUILD_GUIDE.md          # Building containers & troubleshooting
    ├── QUICK_REFERENCE.md      # Quick commands & common fixes
    ├── DOCKER_NOTES.md         # Comprehensive Docker guide
    ├── DOCKERFILE_PATH_NOTES.md # Understanding Dockerfile paths
    └── README.md               # Docker-specific overview
```

---

## 📁 Project Structure

```
user-management-demo/
├── docker/                    # Docker configuration files
│   ├── docker-compose.yml     # Application services (backend + frontend)
│   ├── Dockerfile.backend     # Backend Docker image definition
│   ├── Dockerfile.frontend    # Frontend Docker image definition
│   └── [documentation files]  # See Documentation Guide above
├── db/                        # Database configuration
│   ├── docker-compose.yml     # PostgreSQL database service
│   ├── init.sql              # Database initialization script
│   └── seed.sql              # Database seed data
├── scripts/                   # Utility scripts
│   └── migrate-containers.sh  # Migration helper script
├── user-management-backend-main/  # Backend application (separate Git repo)
└── user-management-frontend/      # Frontend application (separate Git repo)
```

---

## 🚀 Quick Commands

### Start Everything

```bash
# Start database
cd db && docker compose up -d

# Start applications
cd ../docker && docker compose up -d
```

### Access Services

- **Backend API**: http://localhost:13333
- **Frontend**: http://localhost:13000
- **Database**: localhost:5433

### Common Operations

```bash
# View logs
cd docker && docker compose logs -f

# Restart service
docker compose restart <service_name>

# Rebuild after changes
docker compose build && docker compose up -d
```

---

## 🔧 Troubleshooting

**Having issues?** Check these in order:

1. **Quick fixes**: [docker/QUICK_REFERENCE.md](docker/QUICK_REFERENCE.md)
2. **Build issues**: [docker/BUILD_GUIDE.md](docker/BUILD_GUIDE.md)
3. **Path errors**: [docker/DOCKERFILE_PATH_NOTES.md](docker/DOCKERFILE_PATH_NOTES.md)
4. **CORS/Network**: See [docker/DOCKER_NOTES.md](docker/DOCKER_NOTES.md) - Network Configuration section

### Common Issues

| Issue | Solution |
|-------|----------|
| Port already in use | Stop old containers: `docker compose down` |
| Build fails | Check [BUILD_GUIDE.md](docker/BUILD_GUIDE.md) |
| CORS errors | Restart backend: `docker compose restart backend` |
| Can't find Dockerfile | Check [DOCKERFILE_PATH_NOTES.md](docker/DOCKERFILE_PATH_NOTES.md) |

---

## 🏗️ Architecture

This project follows a **Docker-centric** structure:

- ✅ Infrastructure configs centralized in `docker/`
- ✅ Database scripts in `db/` at root level
- ✅ Applications in separate Git repositories
- ✅ Clear separation of concerns

---

## 📝 Environment Variables

Environment variables are managed in application directories:
- Backend: `user-management-backend-main/.env.docker`
- Frontend: `user-management-frontend/.env.docker`

**Important**: After changing `.env.docker` files, restart containers:
```bash
docker compose up -d --force-recreate <service_name>
```

---

## 🎓 Learning Path

**New to Docker?** Follow this learning path:

1. **Basics**: [QUICK_START.md](QUICK_START.md) - Get it running
2. **Understanding**: [docker/DOCKER_NOTES.md](docker/DOCKER_NOTES.md) - Learn concepts
3. **Practice**: [docker/QUICK_REFERENCE.md](docker/QUICK_REFERENCE.md) - Common tasks
4. **Production**: [DEVOPS_SCENARIOS.md](DEVOPS_SCENARIOS.md) - Real-world scenarios

---

## 📦 Git Structure

This repository contains **only infrastructure configuration**. 

- Backend and frontend are **separate Git repositories**
- They are excluded via `.gitignore`
- This allows independent versioning

---

## ⚠️ Important Notes

- Database data persists in `db/data/` (excluded from Git)
- Never commit `.env` files or database data
- Always use `--force-recreate` when environment variables change
- Database runs separately for better separation of concerns

---

## 🆘 Need Help?

1. Check the **Documentation Guide** above
2. Search in [docker/QUICK_REFERENCE.md](docker/QUICK_REFERENCE.md)
3. Review [DEVOPS_SCENARIOS.md](DEVOPS_SCENARIOS.md) for production issues
4. Check container logs: `docker compose logs -f`

---

**Last Updated**: After restructuring to Docker-centric architecture
