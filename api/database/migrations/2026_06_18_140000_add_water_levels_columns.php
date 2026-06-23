<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Migration water_levels awal kehilangan banyak kolom yang ada di produksi & dipakai aplikasi
 * (mis. rata_rata_skor pada endpoint /api/dashboard). Tambahkan semuanya secara aman.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('water_levels', function (Blueprint $table) {
            if (!Schema::hasColumn('water_levels', 'status')) {
                $table->string('status', 30)->nullable();
            }
            if (!Schema::hasColumn('water_levels', 'jarak_ke_bibir')) {
                $table->decimal('jarak_ke_bibir', 8, 2)->nullable()->default(0);
            }
            foreach (['kondisi_aliran','risiko','kapasitas_drainase'] as $col) {
                if (!Schema::hasColumn('water_levels', $col)) {
                    $table->string($col, 255)->nullable();
                }
            }
            foreach (['skor_ketinggian','skor_jarak','skor_aliran','skor_risiko','skor_drainase'] as $col) {
                if (!Schema::hasColumn('water_levels', $col)) {
                    $table->integer($col)->nullable()->default(0);
                }
            }
            if (!Schema::hasColumn('water_levels', 'rata_rata_skor')) {
                $table->decimal('rata_rata_skor', 5, 2)->nullable()->default(0);
            }
            if (!Schema::hasColumn('water_levels', 'keterangan')) {
                $table->text('keterangan')->nullable();
            }
        });

        // Produksi: no_water_level varchar & nullable (migration awal: integer NOT NULL)
        Schema::table('water_levels', function (Blueprint $table) {
            $table->string('no_water_level', 255)->nullable()->change();
        });
    }

    public function down(): void
    {
        Schema::table('water_levels', function (Blueprint $table) {
            $table->dropColumn([
                'status','jarak_ke_bibir','kondisi_aliran','risiko','kapasitas_drainase',
                'skor_ketinggian','skor_jarak','skor_aliran','skor_risiko','skor_drainase',
                'rata_rata_skor','keterangan',
            ]);
        });
    }
};
