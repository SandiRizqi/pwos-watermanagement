#!/usr/bin/env bash
set -e

cd /var/www/html/api

# Pastikan permission storage benar (untuk volume yang ter-mount)
chown -R www-data:www-data storage bootstrap/cache || true

# Generate APP_KEY jika belum diisi di .env
if [ -z "${APP_KEY}" ]; then
  echo "[entrypoint] APP_KEY kosong, men-generate..."
  php artisan key:generate --force || true
fi

# Symlink storage agar /storage bisa diakses publik
php artisan storage:link || true

# Cache konfigurasi untuk performa (production)
php artisan config:cache || true
php artisan route:cache || true

# Jalankan migrasi otomatis bila RUN_MIGRATIONS=true (default: true)
if [ "${RUN_MIGRATIONS:-true}" = "true" ]; then
  echo "[entrypoint] Menjalankan migrasi database..."
  php artisan migrate --force || echo "[entrypoint] WARNING: migrate gagal, cek koneksi DB."
fi

echo "[entrypoint] Siap. Menyalakan PHP-FPM + Nginx..."
exec "$@"
