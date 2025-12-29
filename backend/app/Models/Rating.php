<?php
namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Rating extends Model
{
    protected $fillable = ['user_id', 'futsal_id', 'rating'];

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function futsal()
    {
        return $this->belongsTo(Futsal::class);
    }
}
