# syntax=docker/dockerfile:1

########################
# 1. DEPS STAGE
# Cài đặt dependencies (Cache lại layer này nếu package.json không đổi)
########################
FROM node:22-slim AS deps
WORKDIR /app

# Copy file package để tận dụng cache
COPY package*.json ./
RUN npm ci

########################
# 2. BUILD STAGE
########################
FROM node:22-slim AS builder
WORKDIR /app

# Copy dependencies từ deps stage
COPY --from=deps /app/node_modules ./node_modules

# Copy toàn bộ source code
COPY . .

# --- CHÌA KHÓA Ở ĐÂY ---
# Đặt biến môi trường để Next.js bỏ qua Lint và Typecheck
ENV DOCKER_BUILD=true
# Tắt Telemetry cho gọn log
ENV NEXT_TELEMETRY_DISABLED=1

# Build Next.js (ra thư mục .next)
RUN npm run build

########################
# 3. RUNTIME STAGE
########################
FROM node:22-slim AS runner
WORKDIR /app

ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1

# Cài đặt openssl cho runtime (cần thiết cho một số tính năng của Next.js/Prisma)
RUN apt-get update -y && apt-get install -y openssl ca-certificates && rm -rf /var/lib/apt/lists/*

# Tạo user và group cho security
RUN groupadd --system --gid 1001 nodejs
RUN useradd --system --uid 1001 nextjs

# Copy thư mục public (ảnh, static files)
COPY --from=builder /app/public ./public

# Copy thư mục .next/static (CSS, JS chunks)
COPY --from=builder --chown=nextjs:nodejs /app/.next/static ./.next/static

# Copy chế độ STANDALONE (Tự động gom code cần thiết vào server.js)
# Lưu ý: Cần có output: "standalone" trong next.config.mjs
COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./

USER nextjs

EXPOSE 3000

ENV PORT=3000

# Trong chế độ standalone, ta chạy server.js thay vì npm start
CMD ["node", "server.js"]