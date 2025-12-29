<?php
namespace App\Models;

use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Contracts\Auth\MustVerifyEmail;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;
use Illuminate\Database\Eloquent\Factories\HasFactory;

class User extends Authenticatable implements MustVerifyEmail
{
    use HasApiTokens, HasFactory, Notifiable;

    protected $fillable = [
        'name', 'email', 'password', 'phone', 'role',
        'age', 'futsal_name', 'location', 'lat', 'lng', 'organization'
    ];

    protected $hidden = [
        'password', 'remember_token',
    ];

    protected $casts = [
        'email_verified_at' => 'datetime',
        'lat' => 'double',
        'lng' => 'double',
        'age' => 'integer',
    ];
    // Override to use custom API notification
    public function sendEmailVerificationNotification()
    {
        $this->notify(new \App\Notifications\VerifyApiEmail);
    }
      // Ratings received by this owner (futsal)
    public function ratings()
    {
        return $this->hasMany(\App\Models\Rating::class, 'futsal_id');
    }
}
