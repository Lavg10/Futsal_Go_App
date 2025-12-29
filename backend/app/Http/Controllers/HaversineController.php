<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;

class HaversineController extends Controller
{
    // Haversine function to calculate distance
    public function haversine(Request $request)
    {
        
        $lat1 = $request->input('lat1');
        $lon1 = $request->input('lon1');
        $lat2 = $request->input('lat2');
        $lon2 = $request->input('lon2');

        
        $earthRadius = 6371;

        // Convert degrees to radians
        $dLat = deg2rad($lat2 - $lat1);
        $dLon = deg2rad($lon2 - $lon1);

        // Haversine formula
        $a = sin($dLat / 2) * sin($dLat / 2) +
            cos(deg2rad($lat1)) * cos(deg2rad($lat2)) *
            sin($dLon / 2) * sin($dLon / 2);
        $c = 2 * atan2(sqrt($a), sqrt(1 - $a));

        
        $distance = $earthRadius * $c;

        // Return distance as a response
        return response()->json([
            'distance' => $distance
        ]);
    }
}
