# Stage 1: Build
FROM node:22-alpine AS build-stage

WORKDIR /app

COPY package*.json ./
COPY .npmrc ./
RUN npm ci

COPY . .
RUN npm run build

# Stage 2: Production
# Runs nginx entirely as an unprivileged user. Hardened runtimes (such as Temps)
# drop CAP_CHOWN, and the root nginx master fails at startup when it tries to
# chown /var/cache/nginx/*. The unprivileged image needs no capabilities.
FROM nginxinc/nginx-unprivileged:alpine AS production-stage

# SPA nginx config: the app is built with Vite base "/" outside GitHub Actions.
USER root
RUN cat > /etc/nginx/conf.d/default.conf <<'EOF'
server {
  # Unprivileged processes cannot bind ports below 1024.
  listen 8080;
  server_name _;
  root /usr/share/nginx/html;
  index index.html;

  # Emit a relative Location so the browser keeps the current host:port.
  absolute_redirect off;

  location / {
    try_files $uri $uri/ /index.html;
  }
}
EOF
USER 101

COPY --from=build-stage /app/dist /usr/share/nginx/html

EXPOSE 8080
