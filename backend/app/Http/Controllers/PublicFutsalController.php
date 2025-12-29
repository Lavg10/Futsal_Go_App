<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\User;
use App\Models\Ground;

class PublicFutsalController extends Controller
{
    // GET /api/public/futsals
    public function index()
    {
        // Only users with futsal_name and lat/lng are futsals
        $futsals = User::whereNotNull('futsal_name')
            ->whereNotNull('lat')
            ->whereNotNull('lng')
            ->get();

        // Attach first ground image (cover photo) if available
        $futsals = $futsals->map(function($f) {
            $arr = $f->toArray();
            $ground = Ground::where('futsal_id', $f->id)->first();
            $arr['coverPhoto'] = $ground && is_array($ground->images) && count($ground->images) > 0 ? $ground->images[0] : null;
            return $arr;
        });

        return response()->json($futsals);
    }

    // GET /api/public/futsals/{id}/grounds
    public function grounds($id)
    {
        $grounds = Ground::where('futsal_id', $id)->get();
        return response()->json($grounds);
    }
}
