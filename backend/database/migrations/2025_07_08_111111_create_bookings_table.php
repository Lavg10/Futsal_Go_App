<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up()
    {
        Schema::create('bookings', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained('users');
            $table->foreignId('futsal_id')->constrained('users');
            $table->foreignId('ground_id')->constrained('grounds');
            $table->string('ground_name');
            $table->string('date');
            $table->string('status')->default('pending');
            $table->string('time_slot')->nullable();
            $table->json('time_slots')->nullable();
            $table->string('purpose')->nullable();
            $table->string('entry_fee')->nullable();
            $table->string('tournament_name')->nullable();
            $table->string('prize')->nullable();
            $table->timestamps();
        });
    }

    public function down()
    {
        Schema::dropIfExists('bookings');
    }
};
