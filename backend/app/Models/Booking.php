<?php
 

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Factories\HasFactory;

class Booking extends Model
  
{
   
    use HasFactory;

    protected $fillable = [
        'user_id',
        'futsal_id',
        'ground_id',
        'ground_name',
        'date',
        'status',
        'time_slot',
        'time_slots',
        'purpose',
        'entry_fee',
        'price',
        'tournament_name',
        'prize',
        'team_limit',
    ];

    protected $casts = [
        'time_slots' => 'array',
    ];
    
    public function user()
    {
        return $this->belongsTo(\App\Models\User::class, 'user_id');
    }
    
public function ground()
{
    return $this->belongsTo(\App\Models\Ground::class, 'ground_id');
}

}
