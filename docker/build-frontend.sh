#!/bin/bash
# ============================================
# Script để build Frontend NuxtJS ra dist folder
# ============================================

set -e  # Exit on error

echo "🔨 Building NuxtJS frontend..."

# Di chuyển đến thư mục frontend
cd "$(dirname "$0")/../user-management-frontend"

# Kiểm tra xem pnpm đã được cài đặt chưa
if ! command -v pnpm &> /dev/null; then
    echo "❌ pnpm chưa được cài đặt. Đang cài đặt..."
    npm install -g pnpm
fi

# Cài đặt dependencies nếu chưa có
if [ ! -d "node_modules" ]; then
    echo "📦 Installing dependencies..."
    pnpm install --frozen-lockfile
fi

# Build frontend (NuxtJS sẽ tự động tạo folder .output)
# Set API base URL để frontend biết gọi API qua nginx proxy
# Với setup single container, API sẽ ở /api (relative path)
# Nginx sẽ proxy /api đến backend
echo "🏗️  Building production bundle..."
export NUXT_PUBLIC_API_BASE_URL=/api
# Dùng nuxt generate để tạo static files (pre-render)
# Hoặc dùng nuxt build với nitro prerender config
pnpm run build

# Kiểm tra xem build có thành công không
if [ ! -d ".output" ]; then
    echo "❌ Build failed! Folder .output không tồn tại."
    exit 1
fi

# Tạo folder dist nếu chưa có (để copy output)
DIST_DIR="../docker/dist"
mkdir -p "$DIST_DIR"

# Copy .output/public vào dist (đây là static files cho nginx)
echo "📋 Copying build output to dist folder..."
if [ -d ".output/public" ]; then
    # Copy tất cả files từ .output/public vào dist
    cp -r .output/public/* "$DIST_DIR/" 2>/dev/null || true
    echo "✅ Copied static files from .output/public"
else
    echo "❌ Error: .output/public folder not found!"
    echo "   Make sure NuxtJS build completed successfully."
    exit 1
fi

# Kiểm tra xem có file index.html không
if [ ! -f "$DIST_DIR/index.html" ]; then
    echo "⚠️  Warning: index.html not found in dist folder"
    echo "   This might cause issues with nginx serving."
fi

echo "✅ Build completed! Output saved to: $DIST_DIR"
echo ""
echo "📝 Note: NuxtJS build tạo ra:"
echo "   - .output/public: Static files (HTML, CSS, JS, images)"
echo "   - .output/server: Server-side code (cho SSR)"
echo ""
echo "💡 Để chạy preview local: pnpm run preview"

