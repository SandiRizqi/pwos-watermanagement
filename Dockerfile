# =============================================================================
# Water Management System - Single Docker Image
# Menggabungkan: Laravel API + Dashboard (static) + GIS (static)
# Disajikan oleh Nginx + PHP-FPM dalam satu container.
# Database: PostgreSQL eksternal (lihat .env).
# =============================================================================

# ---------- Stage 1: Build Dashboard (static / SPA) ----------
FROM node:20-alpine AS dashboard-build
WORKDIR /app
COPY dashboard/package*.json ./
RUN npm ci
COPY dashboard/ ./
# Pakai path relatif -> same-origin, image tidak terikat domain.
ENV NUXT_PUBLIC_API_URL=/api \
    NUXT_PUBLIC_STORAGE_URL=/storage
RUN npm run generate

# ---------- Stage 2: Build GIS (static, base path /gis/) ----------
FROM node:20-alpine AS gis-build
WORKDIR /app
COPY gis-app/package*.json ./
RUN npm ci
COPY gis-app/ ./
# apiBase kosong -> komponen GIS memanggil /api dan /storage secara relatif.
ENV NUXT_PUBLIC_API_BASE="" \
    NUXT_APP_BASE_URL=/gis/
RUN npm run generate

# ---------- Stage 3: Laravel dependencies (Composer) ----------
FROM composer:2 AS vendor
WORKDIR /app
COPY api/composer.json api/composer.lock ./
RUN composer install --no-dev --no-scripts --no-autoloader --prefer-dist --ignore-platform-reqs
COPY api/ ./
RUN composer dump-autoload --optimize --no-dev

# ---------- Stage 4: Runtime (Nginx + PHP-FPM) ----------
FROM php:8.3-fpm-bookworm AS app

# Dependencies sistem + ekstensi PHP (termasuk pdo_pgsql untuk PostgreSQL)
RUN apt-get update && apt-get install -y --no-install-recommends \
        nginx supervisor postgresql-client \
        libpq-dev libzip-dev libpng-dev libonig-dev libxml2-dev \
        zip unzip \
    && docker-php-ext-install -j"$(nproc)" \
        pdo_pgsql pgsql zip gd bcmath mbstring xml \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

WORKDIR /var/www/html/api

# Laravel app + vendor
COPY --from=vendor /app /var/www/html/api

# Frontend static
COPY --from=dashboard-build /app/.output/public /var/www/html/dashboard
COPY --from=gis-build       /app/.output/public /var/www/html/gis-root/gis

# Konfigurasi Nginx, Supervisor, Entrypoint
COPY docker/nginx.conf       /etc/nginx/sites-available/default
COPY docker/supervisord.conf /etc/supervisor/conf.d/app.conf
COPY docker/entrypoint.sh    /usr/local/bin/entrypoint.sh
COPY docker/import-data-pgsql.sql /var/www/html/import-data-pgsql.sql
RUN chmod +x /usr/local/bin/entrypoint.sh

# Permission storage & cache Laravel
RUN chown -R www-data:www-data /var/www/html/api/storage /var/www/html/api/bootstrap/cache \
    && chmod -R 775 /var/www/html/api/storage /var/www/html/api/bootstrap/cache

EXPOSE 80

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["/usr/bin/supervisord", "-c", "/etc/supervisor/conf.d/app.conf"]
