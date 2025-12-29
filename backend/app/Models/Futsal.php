<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;

class Futsal extends Model {
    protected $fillable = ['owner_id','futsal_name','location_name','lat','lng'];
    public function grounds() { return $this->hasMany(Ground::class); }
    public function bookings() { return $this->hasMany(Booking::class); }
    public function ratings() { return $this->hasMany(Rating::class); }
    public function getAverageRatingAttribute() { return $this->ratings()->avg('rating'); }
}
