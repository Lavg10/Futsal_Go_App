<?php
namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\Fixture;
use Illuminate\Support\Facades\Log;

class MatchController extends Controller
{
    // Set schedule for a fixture (match)
    public function setSchedule(Request $request, $id)
    {
        Log::info('SetSchedule request', $request->all());
        $request->validate([
            'match_time' => 'required', // accept any string
        ]);
        $fixture = Fixture::findOrFail($id);
        try {
            $fixture->match_time = \Carbon\Carbon::parse($request->match_time);
        } catch (\Exception $e) {
            return response()->json(['message' => 'Invalid date format', 'error' => $e->getMessage()], 422);
        }
        $fixture->save();
        return response()->json(['message' => 'Schedule updated', 'fixture' => $fixture]);
    }

    // (Optional) Add other methods as needed for score, etc.
}
