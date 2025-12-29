<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Factories\HasFactory;

class Ground extends Model
{
    use HasFactory;

    protected $fillable = [
        'futsal_id',
        'ground_name',
        'type',
        'price',
        'images',
    ];

    protected $casts = [
        'images' => 'array',
    ];

    public function futsal()
    {
        return $this->belongsTo(User::class, 'futsal_id');
    }
}
