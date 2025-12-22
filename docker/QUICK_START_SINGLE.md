# 🚀 Quick Start - Single Container Setup

## Tóm tắt nhanh

Setup để chỉ có **1 container expose port** (frontend port 6201), backend và database chỉ chạy trong internal network.

## Các bước thực hiện

### 1. Build Frontend

```bash
cd docker
chmod +x build-frontend.sh
./build-frontend.sh
```

Script này sẽ:
- Build NuxtJS frontend
- Copy output vào `docker/dist/` folder

### 2. Setup Backend Environment

Đảm bảo file `user-management-backend-main/.env.docker` có:

```env
DB_HOST=database
DB_PORT=5432
DB_DATABASE=testdb
DB_USER=postgres
DB_PASSWORD=postgres
```

### 3. Chạy Docker Compose

```bash
cd docker
docker-compose -f docker-compose.single-container.yml up --build
```

### 4. Truy cập

- **Frontend**: http://localhost:6201
- **API**: http://localhost:6201/api (tự động proxy đến backend)

## Kiến trúc

```
Browser → localhost:6201 (Nginx)
              ↓
         ┌────┴────┐
         │  Nginx  │ (Frontend Container - ONLY PUBLIC PORT)
         └────┬────┘
              │
    ┌─────────┼─────────┐
    │                   │
    ↓                   ↓
Backend:3333      Database:5432
(Internal)        (Internal)
```

## Lưu ý

- **Frontend** (Nginx): Port 6201 (public)
- **Backend** (AdonisJS): Port 3333 (chỉ internal, không expose)
- **Database** (PostgreSQL): Port 5432 (chỉ internal, không expose)

Trong Docker Desktop, bạn sẽ thấy 3 containers, nhưng chỉ có container `frontend` expose port ra ngoài.

## Troubleshooting

### Frontend không load
```bash
# Kiểm tra dist folder
ls -la docker/dist/

# Kiểm tra nginx logs
docker logs user_mgmt_frontend
```

### API không hoạt động
```bash
# Kiểm tra backend logs
docker logs user_mgmt_backend

# Kiểm tra nginx config
docker exec user_mgmt_frontend cat /etc/nginx/conf.d/default.conf
```

### Database connection error
```bash
# Kiểm tra database đã ready
docker exec user_mgmt_db pg_isready -U postgres

# Kiểm tra backend env
docker exec user_mgmt_backend env | grep DB_
```

## Xem chi tiết

Xem file `SINGLE_CONTAINER_SETUP.md` để hiểu rõ hơn về:
- Docker Network
- Nginx Routing
- Best Practices

