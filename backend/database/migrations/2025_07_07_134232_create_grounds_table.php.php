<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
class CreateGroundsTable extends Migration
{
    public function up()
{
    Schema::create('grounds', function (Blueprint $table) {
        $table->id();
        $table->foreignId('futsal_id')->constrained('users')->onDelete('cascade');
        $table->string('ground_name');
        $table->string('type');
        $table->integer('price');
        $table->json('images')->nullable();
        $table->timestamps();
    });
}


    public function down()
    {
        Schema::dropIfExists('grounds');
    }
}