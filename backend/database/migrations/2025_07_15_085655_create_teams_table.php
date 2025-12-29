<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
   public function up()
{
    Schema::create('teams', function (Blueprint $table) {
        $table->id();
        $table->unsignedBigInteger('tournament_id');
        $table->string('team_name');
        $table->string('captain_name');
        $table->string('coach_name')->nullable();
        $table->string('contact');
        $table->string('location');
        $table->timestamps();

        $table->foreign('tournament_id')->references('id')->on('tournaments')->onDelete('cascade');
    });
}

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('teams');
    }
};
