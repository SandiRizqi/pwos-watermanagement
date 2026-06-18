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

> **PENTING:** `docker compose up` hanya membuat **skema** (`php artisan migrate`).
> Data TIDAK ikut otomatis kecuali kamu mengaktifkannya. Inilah kenapa setelah deploy
> tabelnya kosong. Pilih salah satu cara di bawah.

Data sudah dikonversi ke PostgreSQL dan tersimpan di `docker/import-data-pgsql.sql`
(data-only, urutan FK benar, reset sequence). Tabel sistem (migrations, cache, sessions,
jobs) sengaja dilewati.

### Cara A — Otomatis lewat container (paling mudah)

1. Di `.env`, set:

   ```
   IMPORT_DATA=true
   ```

2. Jalankan ulang:

   ```bash
   docker compose up -d --build
   ```

   Entrypoint akan mengimpor data **hanya jika tabel `lokasi` masih kosong** (aman dari dobel).
   Setelah berhasil, kembalikan `IMPORT_DATA=false`.

### Cara B — Manual dengan psql (satu perintah)

Dari mesin yang bisa menjangkau Postgres-mu:

```bash
psql -h DB_HOST -p 5432 -U DB_USERNAME -d DB_DATABASE \
  -v ON_ERROR_STOP=1 -f docker/import-data-pgsql.sql
```

atau lewat container yang sudah punya `psql`:

```bash
docker compose exec app \
  psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USERNAME" -d "$DB_DATABASE" \
  -v ON_ERROR_STOP=1 -f /var/www/html/import-data-pgsql.sql
```

> Jika perlu generate ulang file ini dari dump baru, lihat alternatif **pgloader**
> di `docker/mysql-to-pgsql.load`.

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
