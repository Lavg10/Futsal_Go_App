<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up()
    {
        Schema::create('fixtures', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('tournament_id');
            $table->unsignedBigInteger('team1_id');
            $table->unsignedBigInteger('team2_id')->nullable(); // null for BYE
            $table->integer('round');
            $table->string('pole')->nullable();
            $table->dateTime('match_time')->nullable();
            $table->string('status')->default('pending');
            $table->timestamps();

            // $table->foreign('tournament_id')->references('id')->on('tournaments')->onDelete('cascade');
            
            $table->foreign('tournament_id')->references('id')->on('bookings')->onDelete('cascade');
            $table->foreign('team1_id')->references('id')->on('teams')->onDelete('cascade');
            $table->foreign('team2_id')->references('id')->on('teams')->onDelete('cascade');
        });
    }

    public function down()
    {
        Schema::dropIfExists('fixtures');
    }
};
