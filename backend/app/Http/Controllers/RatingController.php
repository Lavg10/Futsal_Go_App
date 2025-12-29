<?php
namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\User;
use App\Models\Rating;

class RatingController extends Controller
{
    // User rates or updates rating for a user (futsal owner)
    public function rate(Request $request, User $user)
    {
        $validated = $request->validate([
            'rating' => 'required|integer|between:1,5'
        ]);
        $rating = \App\Models\Rating::updateOrCreate(
            [
                'user_id' => $request->user()->id,
                'futsal_id' => $user->id
            ],
            [
                'rating' => $validated['rating']
            ]
        );
        $average = \App\Models\Rating::where('futsal_id', $user->id)->avg('rating');
        return response()->json([
            'average' => $average,
            'user_rating' => $rating->rating
        ]);
    }

    // Get average rating for a user (futsal owner)
    public function average(User $user)
    {
        $average = \App\Models\Rating::where('futsal_id', $user->id)->avg('rating');
        return response()->json([
            'average' => $average
        ]);
    }

    // Get user's own rating for a user (futsal owner)
    public function myRating(User $user, Request $request)
    {
        $rating = \App\Models\Rating::where('futsal_id', $user->id)
            ->where('user_id', $request->user()->id)
            ->first();
        return response()->json([
            'rating' => $rating ? $rating->rating : null
        ]);
    }
}
