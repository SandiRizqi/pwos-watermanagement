<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Melonggarkan kolom yang di migration ber-NOT NULL padahal di produksi (dump)
 * boleh NULL. Mencegah error "null value ... violates not-null constraint" saat impor data.
 * Laravel 12 mendukung ->change() native (tanpa doctrine/dbal).
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('skoring', function (Blueprint $table) {
            $table->string('label_kondisi', 100)->nullable()->change();
        });

        Schema::table('monitoring_harian', function (Blueprint $table) {
            foreach (['skor_kedalaman','skor_jumlah_pokok','skor_durasi','skor_aliran','skor_penyebab','skor_tindakan'] as $col) {
                $table->integer($col)->nullable()->default(0)->change();
            }
            $table->decimal('rata_rata_skor', 5, 2)->nullable()->default(0)->change();
        });

        Schema::table('monitoring_mingguan', function (Blueprint $table) {
            foreach (['skor_aliran','skor_penyebab','skor_tindakan'] as $col) {
                $table->integer($col)->nullable()->default(0)->change();
            }
            $table->decimal('rata_rata_skor', 5, 2)->nullable()->default(0)->change();
        });
    }

    public function down(): void
    {
        // Tidak dikembalikan ke NOT NULL untuk menghindari kegagalan pada data NULL yang sah.
    }
};
