<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up()
    {
        Schema::table('bookings', function (Blueprint $table) {
            if (!Schema::hasColumn('bookings', 'purpose')) {
                $table->string('purpose')->nullable();
            }
            if (!Schema::hasColumn('bookings', 'tournament_name')) {
                $table->string('tournament_name')->nullable();
            }
            if (!Schema::hasColumn('bookings', 'team_limit')) {
                $table->integer('team_limit')->nullable();
            }
            if (!Schema::hasColumn('bookings', 'prize')) {
                $table->string('prize')->nullable();
            }
            if (!Schema::hasColumn('bookings', 'entry_fee')) {
                $table->string('entry_fee')->nullable();
            }
            if (!Schema::hasColumn('bookings', 'price')) {
                $table->string('price')->nullable();
            }
            if (!Schema::hasColumn('bookings', 'time_slots')) {
                $table->json('time_slots')->nullable();
            }
        });
    }

    public function down()
    {
        Schema::table('bookings', function (Blueprint $table) {
            $columns = ['purpose', 'tournament_name', 'team_limit', 'prize', 'entry_fee', 'price', 'time_slots'];
            foreach ($columns as $col) {
                if (Schema::hasColumn('bookings', $col)) {
                    $table->dropColumn($col);
                }
            }
        });
    }
};
