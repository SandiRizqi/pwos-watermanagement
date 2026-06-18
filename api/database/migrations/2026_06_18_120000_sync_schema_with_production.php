<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Menyamakan skema dengan database produksi (dump lama).
 * Migration awal tertinggal beberapa kolom yang dipakai aplikasi & ada di data lama.
 * Semua kolom ditambah secara aman (dengan pengecekan & default).
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('skoring', function (Blueprint $table) {
            if (!Schema::hasColumn('skoring', 'unit')) {
                $table->string('unit', 20)->nullable()->after('id');
            }
        });

        Schema::table('monitoring_harian', function (Blueprint $table) {
            foreach (['skor_kedalaman','skor_jumlah_pokok','skor_durasi','skor_aliran','skor_penyebab','skor_tindakan'] as $col) {
                if (!Schema::hasColumn('monitoring_harian', $col)) {
                    $table->integer($col)->default(0);
                }
            }
            if (!Schema::hasColumn('monitoring_harian', 'rata_rata_skor')) {
                $table->decimal('rata_rata_skor', 5, 2)->default(0);
            }
        });

        Schema::table('monitoring_mingguan', function (Blueprint $table) {
            if (!Schema::hasColumn('monitoring_mingguan', 'id_objek')) {
                $table->string('id_objek', 255)->nullable();
            }
            if (!Schema::hasColumn('monitoring_mingguan', 'status')) {
                $table->string('status', 30)->nullable();
            }
            foreach (['skor_aliran','skor_penyebab','skor_tindakan'] as $col) {
                if (!Schema::hasColumn('monitoring_mingguan', $col)) {
                    $table->integer($col)->default(0);
                }
            }
            if (!Schema::hasColumn('monitoring_mingguan', 'rata_rata_skor')) {
                $table->decimal('rata_rata_skor', 5, 2)->default(0);
            }
        });

        Schema::table('water_level_masters', function (Blueprint $table) {
            if (!Schema::hasColumn('water_level_masters', 'latitude')) {
                $table->string('latitude', 255)->nullable();
            }
            if (!Schema::hasColumn('water_level_masters', 'longitude')) {
                $table->string('longitude', 255)->nullable();
            }
        });

        Schema::table('infrastructure_masters', function (Blueprint $table) {
            if (!Schema::hasColumn('infrastructure_masters', 'latitude')) {
                $table->string('latitude', 255)->nullable();
            }
            if (!Schema::hasColumn('infrastructure_masters', 'longitude')) {
                $table->string('longitude', 255)->nullable();
            }
        });
    }

    public function down(): void
    {
        Schema::table('skoring', fn (Blueprint $t) => $t->dropColumn('unit'));
        Schema::table('monitoring_harian', fn (Blueprint $t) => $t->dropColumn([
            'skor_kedalaman','skor_jumlah_pokok','skor_durasi','skor_aliran','skor_penyebab','skor_tindakan','rata_rata_skor',
        ]));
        Schema::table('monitoring_mingguan', fn (Blueprint $t) => $t->dropColumn([
            'id_objek','status','skor_aliran','skor_penyebab','skor_tindakan','rata_rata_skor',
        ]));
        Schema::table('water_level_masters', fn (Blueprint $t) => $t->dropColumn(['latitude','longitude']));
        Schema::table('infrastructure_masters', fn (Blueprint $t) => $t->dropColumn(['latitude','longitude']));
    }
};
