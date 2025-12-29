<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\Booking;
use App\Models\Ground;
use App\Models\User;
use Illuminate\Support\Facades\Auth;

class RecommendationController extends Controller
{
    // Recommend futsals/grounds for the authenticated user
    public function recommend(Request $request)
    {
        $user = $request->user();
        // 1. Get user's booking history (ground_id)
        $bookings = Booking::where('user_id', $user->id)->get();
        // 2. Get user's rating history (futsal_id, rating)
        $ratings = \App\Models\Rating::where('user_id', $user->id)->get();
        if ($bookings->isEmpty() && $ratings->isEmpty()) {
            // If no history, do NOT recommend anything (empty list)
            return response()->json(['recommendations' => []]);
        }
        // 3. Build user profile: preferred types, price range from bookings
        $typeCounts = [];
        $prices = [];
        foreach ($bookings as $booking) {
            if ($booking->ground_id) {
                $ground = \App\Models\Ground::find($booking->ground_id);
                if ($ground) {
                    $type = $ground->type;
                    $typeCounts[$type] = ($typeCounts[$type] ?? 0) + 1;
                    $prices[] = $ground->price;
                }
            }
        }
        // Also use ratings: if user rated a futsal, add all its ground types/prices to preference
        foreach ($ratings as $rating) {
            $grounds = \App\Models\Ground::where('futsal_id', $rating->futsal_id)->get();
            foreach ($grounds as $ground) {
                $type = $ground->type;
                $typeCounts[$type] = ($typeCounts[$type] ?? 0) + 1;
                $prices[] = $ground->price;
            }
        }
        // Debug: Log user profile
        \Log::info('[RECOMMEND] User profile', [
            'user_id' => $user->id,
            'typeCounts' => $typeCounts,
            'prices' => $prices,
        ]);
        $preferredType = !empty($typeCounts) ? array_search(max($typeCounts), $typeCounts) : null;
        $avgPrice = !empty($prices) ? array_sum($prices) / count($prices) : null;
        // 3. Score all grounds by similarity
        $grounds = Ground::with('futsal')->get();
        // Group grounds by futsal_id
        $futsalGroups = $grounds->groupBy('futsal_id');
        $recommendations = [];
        foreach ($futsalGroups as $futsalId => $groundsGroup) {
            $futsal = $groundsGroup->first()->futsal;
            if (!$futsal) continue;
            // Calculate avg_rating for this futsal
            $ratings = \App\Models\Rating::where('futsal_id', $futsal->id)->pluck('rating');
            if ($ratings->count() === 0) continue; // skip futsals with no ratings
            $avgRating = round($ratings->avg(), 2);
            // Find the best-matching ground for this futsal
            $bestGround = null;
            $bestScore = -INF;
            foreach ($groundsGroup as $g) {
                $score = 0;
                if ($preferredType && $g->type === $preferredType) $score += 2;
                if ($avgPrice && abs($g->price - $avgPrice) <= 200) $score += 1;
                $score += ($avgRating / 5.0) * 2; // add normalized rating
                if ($score > $bestScore) {
                    $bestScore = $score;
                    $bestGround = $g;
                }
            }
            if ($bestScore > 2) {
                // Try to get cover photo from this ground's images
                $coverPhoto = null;
                if (is_array($bestGround->images) && count($bestGround->images) > 0) {
                    $coverPhoto = $bestGround->images[0];
                }
                $recommendations[] = [
                    'ground_id' => $bestGround->id,
                    'ground_name' => $bestGround->ground_name,
                    'type' => $bestGround->type,
                    'price' => $bestGround->price,
                    'avg_rating' => $avgRating,
                    'recommendation_score' => $bestScore,
                    'id' => $futsal->id,
                    'futsal_name' => $futsal->futsal_name,
                    'phone' => $futsal->phone,
                    'location' => $futsal->location,
                    'coverPhoto' => $coverPhoto,
                ];
            }
        }
        // Sort by recommendation_score desc
        usort($recommendations, function($a, $b) {
            return $b['recommendation_score'] <=> $a['recommendation_score'];
        });
        return response()->json(['recommendations' => array_values($recommendations)]);
    }
}
