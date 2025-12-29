<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\Ground;
use Illuminate\Support\Facades\Auth;

class GroundController extends Controller
{
    public function index()
    {
        $grounds = Ground::where('futsal_id', Auth::id())->with('futsal')->latest()->get();
        // Add futsalName to each ground
        $grounds = $grounds->map(function($g) {
            $arr = $g->toArray();
            $arr['futsalName'] = $g->futsal ? $g->futsal->futsal_name : null;
            $arr['futsalId'] = $g->futsal_id;
            return $arr;
        });
        return response()->json($grounds);
    }

    public function store(Request $request)
    {
        // Debug: Log incoming request
        \Log::info('Ground store request', $request->all());

        $request->validate([
            'groundName' => 'required',
            'type' => 'required',
            'price' => 'required|integer|min:1',
            'images' => 'nullable|array|min:1',
        ]);

        $images = $request->images ?? [];
        // If images is a string, decode it
        if (is_string($images)) {
            $images = json_decode($images, true) ?? [];
        }

        $ground = Ground::create([
            'futsal_id' => Auth::id(),
            'ground_name' => $request->groundName,
            'type' => $request->type,
            'price' => $request->price,
            'images' => $images,
        ]);

        if (!$ground) {
            \Log::error('Ground not created', [
                'user_id' => Auth::id(),
                'data' => $request->all(),
            ]);
            return response()->json(['error' => 'Ground not created'], 500);
        }

        return response()->json(['message' => 'Ground added', 'ground' => $ground]);
    }

    public function update(Request $request, $id)
    {
        $ground = Ground::findOrFail($id);
        if ($ground->futsal_id !== Auth::id()) {
            return response()->json(['error' => 'Unauthorized'], 403);
        }

        $ground->update($request->only(['ground_name', 'type', 'price', 'images']));
        return response()->json(['message' => 'Ground updated']);
    }
}
