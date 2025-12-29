<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

class CreateFutsalsTable extends Migration
{
    public function up()
    {
      Schema::create('futsals', function (Blueprint $table) {
    $table->id();
    $table->string('futsalName');
    $table->foreignId('owner_id')->constrained('users');
    $table->timestamps();
});
    }

    public function down()
    {
        Schema::dropIfExists('futsals');
    }
}