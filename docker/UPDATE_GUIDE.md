# 🔄 Hướng dẫn Update Code/Config cho Single Container Setup

## 📋 Tổng quan

Với single container setup, có nhiều cách để update code và config tùy thuộc vào:
- **Loại thay đổi**: Code, Environment variables, hoặc Dependencies
- **Setup bạn đang dùng**: Multi-container hay Supervisor single container

---

## 🚀 Cách 1: Multi-Container Setup (`docker-compose.single-container.yml`)

### ✅ Update Code (Backend/Frontend)

Với setup này, bạn đã dùng **bind mounts** (volumes), nên code changes sẽ tự động reflect:

```yaml
volumes:
  - ../user-management-backend-main:/app  # Backend code
  - ./dist:/usr/share/nginx/html:ro       # Frontend dist
```

**Cách update:**

1. **Backend code thay đổi**:
   ```bash
   # Chỉ cần restart backend service
   docker-compose -f docker-compose.single-container.yml restart backend
   
   # Hoặc nếu dùng hot-reload (npm run dev), không cần restart!
   # Code sẽ tự động reload
   ```

2. **Frontend code thay đổi**:
   ```bash
   # 1. Rebuild frontend
   cd docker
   ./build-frontend.sh
   
   # 2. Restart frontend container (để nginx reload static files)
   docker-compose -f docker-compose.single-container.yml restart frontend
   
   # Hoặc chỉ reload nginx config (không cần restart container)
   docker exec user_mgmt_frontend nginx -s reload
   ```

### ✅ Update Environment Variables

**Backend env** (`user-management-backend-main/.env.docker`):
```bash
# 1. Edit file .env.docker
vim user-management-backend-main/.env.docker

# 2. Restart backend để load env mới
docker-compose -f docker-compose.single-container.yml restart backend
```

**Frontend env** (nếu có):
```bash
# Frontend env được embed vào build, nên cần rebuild
cd docker
export NUXT_PUBLIC_API_BASE_URL=/api  # Set env mới
./build-frontend.sh
docker-compose -f docker-compose.single-container.yml restart frontend
```

### ✅ Update Dependencies

**Backend dependencies**:
```bash
# 1. Update package.json trong host
cd user-management-backend-main
npm install <new-package>

# 2. Rebuild backend image (để install dependencies mới)
docker-compose -f docker-compose.single-container.yml build backend

# 3. Restart với image mới
docker-compose -f docker-compose.single-container.yml up -d backend
```

**Frontend dependencies**:
```bash
# 1. Update package.json trong host
cd user-management-frontend
pnpm add <new-package>

# 2. Rebuild frontend
cd ../docker
./build-frontend.sh

# 3. Restart frontend
docker-compose -f docker-compose.single-container.yml restart frontend
```

---

## 🚀 Cách 2: Supervisor Single Container (`docker-compose.supervisor.yml`)

### ✅ Update Code (Backend/Frontend)

Với setup này, bạn cũng dùng **bind mounts**:

```yaml
volumes:
  - ../user-management-backend-main:/app/backend  # Backend code
  - ./dist:/usr/share/nginx/html:ro             # Frontend dist
```

**Cách update:**

1. **Backend code thay đổi**:
   ```bash
   # Option 1: Restart chỉ backend process trong container
   docker exec user_mgmt_app supervisorctl restart backend
   
   # Option 2: Restart cả container (nếu cần)
   docker-compose -f docker-compose.supervisor.yml restart app
   
   # Option 3: Nếu dùng hot-reload, không cần restart!
   ```

2. **Frontend code thay đổi**:
   ```bash
   # 1. Rebuild frontend
   cd docker
   ./build-frontend.sh
   
   # 2. Reload nginx (không cần restart container)
   docker exec user_mgmt_app nginx -s reload
   
   # Hoặc restart nginx process
   docker exec user_mgmt_app supervisorctl restart nginx
   ```

### ✅ Update Environment Variables

**Cách 1: Dùng docker-compose env** (Recommended):
```bash
# 1. Edit docker-compose.supervisor.yml, thêm/sửa environment variables
vim docker/docker-compose.supervisor.yml

# 2. Restart container để load env mới
docker-compose -f docker-compose.supervisor.yml up -d --force-recreate app
```

**Cách 2: Dùng .env file**:
```bash
# 1. Tạo file .env trong docker/
echo "DB_PASSWORD=newpassword" > docker/.env

# 2. Update docker-compose để load .env
# Thêm vào docker-compose.supervisor.yml:
# env_file:
#   - .env

# 3. Restart container
docker-compose -f docker-compose.supervisor.yml up -d --force-recreate app
```

**Cách 3: Set env khi chạy**:
```bash
# Restart với env mới
docker-compose -f docker-compose.supervisor.yml run --rm \
  -e DB_PASSWORD=newpassword \
  app supervisorctl restart backend
```

### ✅ Update Dependencies

**Backend dependencies**:
```bash
# 1. Update package.json trong host
cd user-management-backend-main
npm install <new-package>

# 2. Rebuild image
docker-compose -f docker-compose.supervisor.yml build app

# 3. Restart container với image mới
docker-compose -f docker-compose.supervisor.yml up -d --force-recreate app
```

**Frontend dependencies**:
```bash
# 1. Update package.json trong host
cd user-management-frontend
pnpm add <new-package>

# 2. Rebuild frontend
cd ../docker
./build-frontend.sh

# 3. Reload nginx
docker exec user_mgmt_app nginx -s reload
```

---

## 🔧 Supervisor Commands (cho Single Container)

Khi dùng supervisor setup, bạn có thể control từng process:

```bash
# Xem status tất cả processes
docker exec user_mgmt_app supervisorctl status

# Restart một process cụ thể
docker exec user_mgmt_app supervisorctl restart backend
docker exec user_mgmt_app supervisorctl restart nginx
docker exec user_mgmt_app supervisorctl restart postgresql

# Stop một process
docker exec user_mgmt_app supervisorctl stop backend

# Start một process
docker exec user_mgmt_app supervisorctl start backend

# Reload supervisor config (sau khi sửa supervisor.conf)
docker exec user_mgmt_app supervisorctl reread
docker exec user_mgmt_app supervisorctl update
```

---

## 📊 So sánh các cách update

| Loại thay đổi | Multi-Container | Supervisor Container |
|--------------|----------------|---------------------|
| **Backend code** | `restart backend` hoặc hot-reload | `supervisorctl restart backend` hoặc hot-reload |
| **Frontend code** | `rebuild + restart frontend` | `rebuild + nginx -s reload` |
| **Backend env** | `restart backend` | `restart app` hoặc `supervisorctl restart backend` |
| **Backend deps** | `build backend + restart` | `build app + restart app` |
| **Frontend deps** | `rebuild + restart frontend` | `rebuild + nginx -s reload` |
| **Database config** | `restart database` | `restart app` |

---

## ⚡ Quick Reference

### Multi-Container Setup

```bash
# Restart backend
docker-compose -f docker-compose.single-container.yml restart backend

# Restart frontend
docker-compose -f docker-compose.single-container.yml restart frontend

# Rebuild và restart tất cả
docker-compose -f docker-compose.single-container.yml up -d --build

# Xem logs
docker-compose -f docker-compose.single-container.yml logs -f backend
docker-compose -f docker-compose.single-container.yml logs -f frontend
```

### Supervisor Single Container

```bash
# Restart container
docker-compose -f docker-compose.supervisor.yml restart app

# Rebuild và restart
docker-compose -f docker-compose.supervisor.yml up -d --build --force-recreate

# Control processes
docker exec user_mgmt_app supervisorctl status
docker exec user_mgmt_app supervisorctl restart backend

# Xem logs
docker logs user_mgmt_app
docker exec user_mgmt_app tail -f /var/log/supervisor/backend.out.log
```

---

## 🎯 Best Practices

1. **Development**: Dùng bind mounts + hot-reload → không cần restart
2. **Code changes**: Chỉ restart service cần thiết, không restart cả stack
3. **Env changes**: Restart service hoặc container để load env mới
4. **Dependencies**: Rebuild image để đảm bảo dependencies được install đúng
5. **Production**: Không dùng bind mounts, rebuild image với code mới

---

## ❓ Troubleshooting

### Code changes không reflect

```bash
# Kiểm tra volumes đã mount đúng chưa
docker inspect user_mgmt_backend | grep Mounts
docker inspect user_mgmt_app | grep Mounts

# Kiểm tra file trong container
docker exec user_mgmt_backend ls -la /app
docker exec user_mgmt_app ls -la /app/backend
```

### Env variables không update

```bash
# Kiểm tra env trong container
docker exec user_mgmt_backend env | grep DB_
docker exec user_mgmt_app env | grep DB_

# Restart để load env mới
docker-compose restart <service>
```

### Supervisor process không start

```bash
# Xem logs
docker exec user_mgmt_app cat /var/log/supervisor/backend.err.log
docker exec user_mgmt_app supervisorctl tail -f backend stderr
```

