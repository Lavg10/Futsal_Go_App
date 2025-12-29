<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\Booking;
use App\Models\Ground;
use Illuminate\Support\Facades\Auth;
use App\Models\User;

class PublicBookingController extends Controller
{
    // GET /api/public/grounds/{ground_id}/tournaments
    public function getTournaments($ground_id)
    {
        $today = now()->toDateString();
        $tournaments = Booking::where('ground_id', $ground_id)
            ->where('purpose', 'tournament')
            ->where('status', 'accepted')
            ->where('date', '>=', $today)
            ->orderBy('date')
            ->get();
        return response()->json($tournaments);
    }
    // POST /api/public/grounds/{ground_id}/book
    public function book(Request $request, $ground_id)
    {
        try {
            $request->validate([
                'date' => 'required|date',
                'time_slot' => 'required|string',
            ]);

            // Check if already booked (user or tournament, only block if not rejected)
            $exists = Booking::where('ground_id', $ground_id)
                ->where('date', $request->date)
                ->whereIn('status', ['pending', 'accepted'])
                ->where(function($q) use ($request) {
                    $q->where('time_slot', $request->time_slot)
                      ->orWhereJsonContains('time_slots', $request->time_slot);
                })
                ->exists();
            if ($exists) {
                return response()->json(['error' => 'This time slot is already pending or booked.'], 409);
            }

            $ground = \App\Models\Ground::findOrFail($ground_id);
            $userId = $request->user() ? $request->user()->id : null;
            if (!$userId) {
                return response()->json(['error' => 'User not authenticated.'], 401);
            }
            $booking = Booking::create([
                'ground_id' => $ground_id,
                'user_id' => $userId,
                'futsal_id' => $ground->futsal_id,
                'ground_name' => $ground->ground_name,
                'date' => $request->date,
                'time_slot' => $request->time_slot,
                'status' => 'pending',
            ]);
            return response()->json(['success' => true, 'message' => 'Booking successful', 'booking' => $booking]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'error' => $e->getMessage(),
                'trace' => config('app.debug') ? $e->getTrace() : null
            ], 500);
        }
    }

    // GET /api/public/grounds/{ground_id}/bookings?date=YYYY-MM-DD
    public function getBookings(Request $request, $ground_id)
    {
        $date = $request->query('date');
        $query = Booking::where('ground_id', $ground_id)
            ->where('status', '!=', 'rejected');
        if ($date) {
            $query->where('date', $date);
        }
        $bookings = $query->get();
        return response()->json($bookings);
    }
}
