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

# Impor data awal bila IMPORT_DATA=true (default: false).
# Pengaman: hanya impor jika tabel 'lokasi' masih kosong (anti-dobel).
if [ "${IMPORT_DATA:-false}" = "true" ] && [ -f /var/www/html/import-data-pgsql.sql ]; then
  export PGPASSWORD="${DB_PASSWORD}"
  PSQL="psql -h ${DB_HOST} -p ${DB_PORT:-5432} -U ${DB_USERNAME} -d ${DB_DATABASE} -t -A"
  ROWS=$($PSQL -c "SELECT COUNT(*) FROM lokasi;" 2>/dev/null || echo "err")
  if [ "$ROWS" = "0" ]; then
    echo "[entrypoint] Mengimpor data awal ke PostgreSQL..."
    $PSQL -v ON_ERROR_STOP=1 -f /var/www/html/import-data-pgsql.sql \
      && echo "[entrypoint] Impor data selesai." \
      || echo "[entrypoint] WARNING: impor data gagal, cek log di atas."
  else
    echo "[entrypoint] Lewati impor: tabel 'lokasi' sudah berisi data (${ROWS} baris)."
  fi
fi

echo "[entrypoint] Siap. Menyalakan PHP-FPM + Nginx..."
exec "$@"
