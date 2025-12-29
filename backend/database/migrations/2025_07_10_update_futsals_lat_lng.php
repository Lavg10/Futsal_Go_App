<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up()
    {
        Schema::table('futsals', function (Blueprint $table) {
            if (!Schema::hasColumn('futsals', 'lat')) {
                $table->decimal('lat', 10, 7)->nullable();
            }
            if (!Schema::hasColumn('futsals', 'lng')) {
                $table->decimal('lng', 10, 7)->nullable();
            }
        });
    }

    public function down()
    {
        Schema::table('futsals', function (Blueprint $table) {
            if (Schema::hasColumn('futsals', 'lat')) {
                $table->dropColumn('lat');
            }
            if (Schema::hasColumn('futsals', 'lng')) {
                $table->dropColumn('lng');
            }
        });
    }
};
