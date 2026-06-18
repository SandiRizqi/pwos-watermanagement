# Deployment Guide — Water Management System

Deploy seluruh sistem (API Laravel + Dashboard + GIS) sebagai **satu Docker image**.
Database memakai **PostgreSQL eksternal** yang sudah ada. Mobile app (Flutter) tidak di-deploy ke server (di-build jadi APK terpisah).

## Arsitektur 1 image

```
┌─────────────────────────── container: water-management ──────────────────────────┐
│  Nginx (port 80)                                                                   │
│    /            → Dashboard (static, hasil `nuxt generate`)                        │
│    /gis         → GIS app   (static, base path /gis/)                              │
│    /api         → Laravel (PHP-FPM)                                                │
│    /storage     → file upload Laravel                                              │
│  PHP-FPM (Laravel 12)                                                               │
└────────────────────────────────────────────────────────────────────────────────┘
              │
              ▼
   PostgreSQL (instance terpisah yang sudah ada)
```

Frontend memakai **path relatif** (`/api`, `/storage`), jadi image tidak terikat domain dan
tidak perlu di-build ulang saat domain berubah.

## Prasyarat

- Docker + Docker Compose di server.
- Instance PostgreSQL aktif dan dapat diakses dari server (host, port, user, password, nama database).

## Langkah Deploy

1. **Siapkan env**

   ```bash
   cp .env.docker.example .env
   # edit .env: isi DB_HOST, DB_DATABASE, DB_USERNAME, DB_PASSWORD, APP_URL
   ```

2. **Build & jalankan**

   ```bash
   docker compose up -d --build
   ```

   Saat start, entrypoint otomatis: generate `APP_KEY` (jika kosong), `storage:link`,
   cache config/route, dan `php artisan migrate --force` (membuat skema di Postgres).

   > Setelah start pertama, salin `APP_KEY` yang ter-generate dari `docker compose logs app`
   > ke file `.env` agar tetap sama di restart berikutnya (penting untuk sesi/enkripsi).

3. **Cek**

   ```bash
   docker compose logs -f app
   ```
   Buka `http://server/` (dashboard), `http://server/gis` (peta), `http://server/api/dashboard` (API).

## Mengisi data lama (MySQL dump → PostgreSQL)

Skema dibuat oleh `php artisan migrate`. Yang perlu dipindah hanya **data**-nya dari dump MySQL
(`rify1129_water-management*.sql`). Cara paling andal pakai **pgloader**:

1. Restore dump ke MySQL sementara (sekali pakai):

   ```bash
   docker run -d --name tmp-mysql -e MYSQL_ALLOW_EMPTY_PASSWORD=1 \
     -e MYSQL_DATABASE=water_management_api -p 3306:3306 mysql:8
   docker exec -i tmp-mysql mysql water_management_api < rify1129_water-management-2.sql
   ```

2. Pastikan skema Postgres sudah ada (sudah otomatis dari langkah Deploy `migrate`).

3. Jalankan pgloader (sesuaikan kredensial di `docker/mysql-to-pgsql.load`):

   ```bash
   docker run --rm -v "$PWD/docker:/work" --network host \
     dimitri/pgloader:latest pgloader /work/mysql-to-pgsql.load
   ```

   File `.load` sudah diset: **data only**, tidak membuat tabel, reset sequence (auto-increment),
   dan melewati tabel sistem (`migrations`, `sessions`, `jobs`, dll).

4. Hapus MySQL sementara: `docker rm -f tmp-mysql`.

## Reverse proxy & HTTPS

Container melayani HTTP port 80. Untuk HTTPS, taruh reverse proxy (Caddy/Nginx/Traefik) di depan,
atau ubah port mapping di `docker-compose.yml` jadi `"8080:80"` lalu arahkan proxy ke `8080`.
Contoh paling mudah: **Caddy** (SSL otomatis Let's Encrypt):

```
domain-anda.com {
    reverse_proxy localhost:80
}
```

## Catatan penting

- **Frontend = build-time**: kalau ingin API di domain BERBEDA dari frontend (bukan same-origin),
  set `--build-arg`/ENV `NUXT_PUBLIC_API_URL` (dashboard) & `NUXT_PUBLIC_API_BASE` (GIS) saat build,
  lalu rebuild image.
- **Upload foto** disimpan di volume `storage_data` agar tidak hilang saat image di-rebuild.
- **Scraper pasang surut** (`/api/gis/tide-samarinda`) butuh akses internet keluar dari container.
- **Mobile app**: arahkan base URL API-nya ke `https://domain-anda.com/api` (build APK terpisah).

## Last update

- 2026-06-18: Setup deployment 1 Docker image + PostgreSQL eksternal.
  - GIS app: URL API yang tadinya hardcode (`api.palmwateros-tap.com`) diubah jadi env-based
    (`NUXT_PUBLIC_API_BASE`, default relatif/same-origin).
  - Laravel: raw SQL dibuat kompatibel Postgres — `DATE(x)` → `x::date`, `LIKE` → `ILIKE`.
  - File baru: `Dockerfile`, `docker/nginx.conf`, `docker/supervisord.conf`,
    `docker/entrypoint.sh`, `docker/mysql-to-pgsql.load`, `docker-compose.yml`,
    `.dockerignore`, `.env.docker.example`, `DEPLOYMENT.md`.
