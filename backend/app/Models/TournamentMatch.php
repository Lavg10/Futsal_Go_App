<?php
namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class TournamentMatch extends Model
{
    use HasFactory;

    protected $fillable = [
        'tournament_id',
        'team_a',
        'team_b',
        'scheduled_at',
        'score_a',
        'score_b',
        'round',
        'completed',
    ];

    protected $casts = [
        'scheduled_at' => 'datetime',
    ];
}
