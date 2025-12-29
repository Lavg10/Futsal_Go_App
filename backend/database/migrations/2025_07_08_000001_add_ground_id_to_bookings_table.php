<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up()
    {
        // This migration is now a no-op because ground_id is included in the create_bookings_table migration.
        // Left intentionally blank to preserve migration order and prevent errors.
    }

    public function down()
    {
        Schema::table('bookings', function (Blueprint $table) {
            if (Schema::hasColumn('bookings', 'ground_id')) {
                $table->dropForeign(['ground_id']);
                $table->dropColumn('ground_id');
            }
        });
    }
};
