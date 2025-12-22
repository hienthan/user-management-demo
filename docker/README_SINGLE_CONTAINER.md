# 📦 Single Container Setup - Tổng hợp

## 🎯 Mục tiêu

Setup để chỉ có **1 container expose port** (port 6201 cho frontend), trong khi backend và database chỉ chạy trong internal Docker network.

## 📁 Files đã tạo

### Core Files
- `docker-compose.single-container.yml` - Docker compose cho multi-container setup (recommended)
- `docker-compose.supervisor.yml` - Docker compose cho true single container (không recommended)
- `Dockerfile.nginx` - Dockerfile cho nginx reverse proxy container
- `Dockerfile.supervisor` - Dockerfile cho single container với supervisor
- `nginx.conf` - Nginx configuration cho reverse proxy
- `supervisor.conf` - Supervisor configuration cho multi-process container
- `build-frontend.sh` - Script để build frontend NuxtJS ra dist folder

### Documentation
- `SINGLE_CONTAINER_SETUP.md` - Hướng dẫn chi tiết về setup và giải thích
- `QUICK_START_SINGLE.md` - Hướng dẫn nhanh để bắt đầu
- `README_SINGLE_CONTAINER.md` - File này

## 🚀 Cách sử dụng (Recommended)

### Bước 1: Build Frontend
```bash
cd docker
chmod +x build-frontend.sh
./build-frontend.sh
```

### Bước 2: Chạy Docker Compose
```bash
cd docker
docker-compose -f docker-compose.single-container.yml up --build
```

### Bước 3: Truy cập
- Frontend: http://localhost:6201
- API: http://localhost:6201/api

## 🔍 Giải thích ngắn gọn

### Docker Network

Docker Network cho phép các containers communicate với nhau bằng **service name**:

```yaml
services:
  frontend:
    networks:
      - app_net
  backend:
    networks:
      - app_net
```

→ Frontend có thể gọi backend bằng `http://backend:3333`

### Nginx Reverse Proxy

Nginx đóng vai trò:
1. **Serve static files** từ `dist/` folder (frontend)
2. **Proxy API requests** từ `/api` đến `http://backend:3333/api`

```nginx
location /api {
    proxy_pass http://backend;  # backend là service name
}
```

### Port Exposure

- **Frontend (Nginx)**: Port 6201 → Expose ra ngoài
- **Backend**: Port 3333 → Chỉ internal network
- **Database**: Port 5432 → Chỉ internal network

## ❓ Câu hỏi thường gặp

### Q: Tại sao vẫn thấy 3 containers trong Docker Desktop?

A: Với `docker-compose.single-container.yml`, bạn vẫn sẽ thấy 3 containers, nhưng chỉ có container `frontend` expose port ra ngoài. Đây là best practice.

Nếu muốn chỉ thấy đúng 1 container, dùng `docker-compose.supervisor.yml` (không recommended).

### Q: Làm sao để frontend biết gọi API ở đâu?

A: Khi build frontend, script `build-frontend.sh` sẽ set `NUXT_PUBLIC_API_BASE_URL=/api`. Frontend sẽ gọi `/api/users` và nginx sẽ proxy đến backend.

### Q: Database có thể access từ host machine không?

A: Với setup hiện tại, database KHÔNG expose port ra ngoài. Nếu cần access từ host, uncomment dòng `ports` trong `docker-compose.single-container.yml`:

```yaml
database:
  ports:
    - "7201:5432"  # Uncomment dòng này
```

### Q: Có thể dùng cách này cho production không?

A: **Không recommended**. Best practice cho production:
- Database chạy trên dedicated server hoặc managed service
- Backend và Frontend tách riêng containers
- Dùng load balancer (nginx, traefik, etc.)

## 📚 Tài liệu tham khảo

- Xem `SINGLE_CONTAINER_SETUP.md` để hiểu chi tiết
- Xem `QUICK_START_SINGLE.md` để bắt đầu nhanh

