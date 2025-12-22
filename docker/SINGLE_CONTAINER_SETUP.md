# 🐳 Single Container Setup Guide

## 📋 Tổng quan

Hướng dẫn này giải thích cách setup để chỉ có **1 container duy nhất** visible trong Docker Desktop, với:

- **Frontend**: NuxtJS (static files từ `dist` folder) - Port **6201** (public)
- **Backend**: AdonisJS - Port **3333** (chỉ internal, không expose)
- **Database**: PostgreSQL - Port **5432** (chỉ internal, không expose)

## 🎯 Có 2 cách tiếp cận:

### Cách 1: Multi-Container với Internal Network (Recommended)

- **File**: `docker-compose.single-container.yml`
- **Ưu điểm**: Best practice, dễ maintain, dễ scale
- **Nhược điểm**: Vẫn thấy 3 containers trong Docker Desktop (nhưng chỉ 1 expose port)

### Cách 2: True Single Container với Supervisor

- **File**: `docker-compose.supervisor.yml`
- **Ưu điểm**: Chỉ thấy đúng 1 container trong Docker Desktop
- **Nhược điểm**: Không phải best practice, khó maintain, không scale được

---

## 🚀 Cách 1: Multi-Container Setup (Recommended)

### Kiến trúc

```
┌─────────────────────────────────────────┐
│  Docker Host                            │
│                                         │
│  ┌──────────────────────────────────┐  │
│  │  app_net (bridge network)        │  │
│  │                                   │  │
│  │  ┌──────────┐  ┌──────────────┐  │  │
│  │  │ Frontend │  │   Backend    │  │  │
│  │  │ (Nginx)  │──│  (AdonisJS)  │  │  │
│  │  │ :6201    │  │   :3333      │  │  │
│  │  └────┬─────┘  └──────┬───────┘  │  │
│  │       │                │          │  │
│  │       │                └──────┐   │  │
│  │       │                       │   │  │
│  │       │                  ┌────▼───┘  │
│  │       │                  │ Database  │  │
│  │       │                  │(PostgreSQL│  │
│  │       │                  │  :5432)   │  │
│  │       │                  └───────────┘  │
│  │       │                                 │
│  └───────┼─────────────────────────────────┘
│          │
│          │ Port 6201 (ONLY PUBLIC PORT)
└──────────┼─────────────────────────────────
           │
    Browser/Client
```

### Các bước setup:

#### Bước 1: Build Frontend ra dist folder

```bash
# Chạy script build
cd docker
chmod +x build-frontend.sh
./build-frontend.sh

# Hoặc build manual:
cd ../user-management-frontend
pnpm install
pnpm run build
# Copy .output/public vào docker/dist/
```

#### Bước 2: Tạo .env.docker cho backend

Đảm bảo file `user-management-backend-main/.env.docker` có:

```env
DB_HOST=database
DB_PORT=5432
DB_DATABASE=testdb
DB_USER=postgres
DB_PASSWORD=postgres
```

#### Bước 3: Chạy Docker Compose

```bash
cd docker
docker-compose -f docker-compose.single-container.yml up --build
```

#### Bước 4: Truy cập ứng dụng

- **Frontend**: http://localhost:6201
- **API**: http://localhost:6201/api (được proxy đến backend)

### Giải thích về Network

#### Docker Network là gì?

Docker Network là một cách để các containers communicate với nhau. Có 3 loại network chính:

1. **Bridge Network** (default): Containers có thể communicate với nhau bằng service name
2. **Host Network**: Containers dùng network của host machine
3. **None Network**: Containers không có network

#### Trong setup này:

- Tất cả containers join vào network `app_net` (bridge)
- Containers có thể communicate bằng **service name**:
  - Frontend → Backend: `http://backend:3333`
  - Backend → Database: `database:5432`
- Chỉ có Frontend expose port `6201` ra ngoài
- Backend và Database chỉ accessible từ trong network

### Giải thích về Nginx Routing

Nginx config (`nginx.conf`) hoạt động như sau:

```nginx
# 1. API Requests → Proxy đến Backend
location /api {
    proxy_pass http://backend;  # backend là service name trong docker-compose
}

# 2. Frontend Routes → Serve Static Files
location / {
    try_files $uri $uri/ /index.html;  # SPA routing
}
```

**Flow của một request:**

1. Browser gửi request đến `http://localhost:6201/api/users`
2. Nginx nhận request tại port 6201
3. Nginx match pattern `/api` → proxy đến `http://backend:3333/api/users`
4. Backend xử lý và trả response
5. Nginx forward response về browser

**Flow của frontend route:**

1. Browser gửi request đến `http://localhost:6201/users`
2. Nginx nhận request tại port 6201
3. Nginx không match `/api` → serve static file từ `/usr/share/nginx/html`
4. Nginx tìm file `users/index.html` hoặc fallback về `index.html` (SPA routing)

---

## 🚀 Cách 2: True Single Container với Supervisor

### Kiến trúc

```
┌─────────────────────────────────────────┐
│  Docker Host                            │
│                                         │
│  ┌──────────────────────────────────┐  │
│  │  Single Container                │  │
│  │  (Supervisor manages processes)  │  │
│  │                                   │  │
│  │  ┌──────────┐  ┌──────────────┐ │  │
│  │  │ Frontend │  │   Backend    │ │  │
│  │  │ (Nginx)  │──│  (AdonisJS)  │ │  │
│  │  │ :6201    │  │   :3333      │ │  │
│  │  └──────────┘  └──────┬───────┘ │  │
│  │                       │          │  │
│  │                  ┌────▼──────┐   │  │
│  │                  │ Database  │   │  │
│  │                  │(PostgreSQL │   │  │
│  │                  │  :5432)    │   │  │
│  │                  └────────────┘   │  │
│  └───────────────────────────────────┘  │
│          │                               │
│          │ Port 6201 (ONLY PUBLIC PORT)  │
└──────────┼───────────────────────────────
           │
    Browser/Client
```

### Các bước setup:

#### Bước 1: Build Frontend

```bash
cd docker
./build-frontend.sh
```

#### Bước 2: Chạy Docker Compose

```bash
cd docker
docker-compose -f docker-compose.supervisor.yml up --build
```

### Supervisor là gì?

Supervisor là một process manager cho Linux, cho phép chạy nhiều processes trong 1 container:

- **PostgreSQL**: Database server
- **Backend**: AdonisJS application
- **Nginx**: Frontend web server

Supervisor đảm bảo tất cả processes đều chạy và tự động restart nếu crash.

---

## 📝 Best Practices vs Requirements

### ⚠️ Lưu ý quan trọng:

1. **Best Practice**: Tách riêng database và application containers

   - Database có lifecycle riêng
   - Dễ scale và maintain
   - Database thường chạy trên dedicated server

2. **Yêu cầu của bạn**: Chỉ thấy 1 container trong Docker Desktop
   - Cách 1: Vẫn có 3 containers nhưng chỉ 1 expose port
   - Cách 2: Đúng 1 container với supervisor (không recommended)

### Khuyến nghị:

- **Development**: Dùng Cách 1 (multi-container với internal network)
- **Production**: Tách riêng database và application
- **Demo/Testing**: Có thể dùng Cách 2 nếu thực sự cần 1 container duy nhất

---

## 🔧 Troubleshooting

### Frontend không load được

```bash
# Kiểm tra dist folder có tồn tại không
ls -la docker/dist/

# Kiểm tra nginx logs
docker logs user_mgmt_frontend
```

### Backend không connect được database

```bash
# Kiểm tra backend logs
docker logs user_mgmt_backend

# Kiểm tra database đã ready chưa
docker exec user_mgmt_db pg_isready -U postgres
```

### API requests trả về 502 Bad Gateway

- Kiểm tra backend đã start chưa: `docker logs user_mgmt_backend`
- Kiểm tra nginx config: `docker exec user_mgmt_frontend cat /etc/nginx/conf.d/default.conf`
- Kiểm tra network: `docker network inspect docker_app_net`

---

## 📚 Tài liệu tham khảo

- [Docker Networking](https://docs.docker.com/network/)
- [Nginx Reverse Proxy](https://nginx.org/en/docs/http/ngx_http_proxy_module.html)
- [Supervisor Documentation](http://supervisord.org/)
- [NuxtJS Deployment](https://nuxt.com/docs/getting-started/deployment)
