<?php

namespace App\Http\Controllers;

use App\Models\Booking;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;

class BookingController extends Controller
{
    // Get all bookings for a user (history), most recent first
    public function userHistory(Request $request)
    {
        $userId = $request->user()->id;
        $bookings = Booking::where('user_id', $userId)
            ->orderByDesc('date')
            ->orderByDesc('created_at')
            ->get();
        return response()->json($bookings);
    }
    public function index($status)
    {
        $bookings = Booking::where('futsal_id', Auth::id())
            ->with('user:id,name')
            ->where('status', $status)
            ->latest()->get();
        $bookings = $bookings->map(function($b) {
            $arr = $b->toArray();
            $arr['user_name'] = isset($b->user) ? ($b->user->name ?? '') : '';
            return $arr;
        });
        return response()->json($bookings);
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'ground_id' => 'nullable|integer',
            'ground_name' => 'required',
            'date' => 'required',
            'time_slot' => 'nullable',
            'time_slots' => 'nullable|array',
            'purpose' => 'nullable',
            'entry_fee' => 'nullable',
            'price' => 'nullable',
            'tournament_name' => 'nullable',
            'prize' => 'nullable',
        ]);

        // Check for conflicts with already accepted bookings (user or tournament)
        $groundId = $validated['ground_id'] ?? null;
        $date = $validated['date'];
        $timeSlot = $validated['time_slot'] ?? null;
        $timeSlots = $validated['time_slots'] ?? [];
        if ($groundId && $date) {
            $conflictQuery = Booking::where('ground_id', $groundId)
                ->where('date', $date)
                ->whereIn('status', ['pending', 'accepted']);
            if (!empty($timeSlots)) {
                $conflictQuery->where(function($q) use ($timeSlots) {
                    foreach ($timeSlots as $slot) {
                        $q->orWhere('time_slot', $slot);
                        $q->orWhereJsonContains('time_slots', $slot);
                    }
                });
            } elseif ($timeSlot) {
                $conflictQuery->where(function($q) use ($timeSlot) {
                    $q->where('time_slot', $timeSlot);
                    $q->orWhereJsonContains('time_slots', $timeSlot);
                });
            }
            $conflict = $conflictQuery->exists();
            if ($conflict) {
                return response()->json(['error' => 'This time slot is already booked.'], 409);
            }
        }

        $bookingData = [
            'user_id' => $request->user()->id,
            'futsal_id' => Auth::id(),
            'ground_name' => $validated['ground_name'],
            'date' => $validated['date'],
            'time_slot' => $validated['time_slot'] ?? null,
            'time_slots' => $validated['time_slots'] ?? [],
            'purpose' => $validated['purpose'] ?? null,
            'entry_fee' => $validated['entry_fee'] ?? null,
            'price' => $validated['price'] ?? null,
            'tournament_name' => $validated['tournament_name'] ?? null,
            'prize' => $validated['prize'] ?? null,
            'status' => 'pending',
        ];
        // Only set ground_id if present (for tournament bookings)
        if (isset($validated['ground_id'])) {
            $bookingData['ground_id'] = $validated['ground_id'];
        }
        \Log::info('BookingController@store bookingData', $bookingData);
        $booking = Booking::create($bookingData);
        \Log::info('BookingController@store created booking', $booking->toArray());

        return response()->json(['message' => 'Booking created', 'booking' => $booking]);
    }

    public function updateStatus($id, Request $request)
    {
        $booking = Booking::findOrFail($id);
        $request->validate(['status' => 'required|in:pending,accepted,rejected']);
        $booking->status = $request->status;
        $booking->save();

        return response()->json(['message' => 'Status updated']);
    }

    public function upcomingTournaments()
    {
        $bookings = Booking::where('futsal_id', Auth::id())
            ->where('purpose', 'tournament')
            ->where('status', 'accepted')
            ->with('ground:id,type')
            ->get();

        // Extra debug: log all grounds and all bookings for troubleshooting
        $allGrounds = \App\Models\Ground::all();
        \Illuminate\Support\Facades\Log::info('All grounds', $allGrounds->toArray());
        $allBookings = \App\Models\Booking::all();
        \Illuminate\Support\Facades\Log::info('All bookings', $allBookings->toArray());

        // Debug: Log ground and ground_type for each booking
        \Illuminate\Support\Facades\Log::info('BookingController@upcomingTournaments bookings count', ['count' => $bookings->count()]);
        foreach ($bookings as $b) {
            \Illuminate\Support\Facades\Log::info('BookingController@upcomingTournaments booking', [
                'id' => $b->id,
                'ground_id' => $b->ground_id,
                'ground' => $b->ground,
                'ground_type' => isset($b->ground) ? ($b->ground->type ?? null) : null,
            ]);
        }

        $result = $bookings->map(function($b) {
            $arr = $b->toArray();
            // Prefer ground relation type, fallback to Booking.type if present
            if (isset($b->ground) && !empty($b->ground->type)) {
                $arr['ground_type'] = $b->ground->type;
            } elseif (!empty($b->type)) {
                $arr['ground_type'] = $b->type;
            } else {
                $arr['ground_type'] = '';
            }
            return $arr;
        })->values();
        return response()->json($result);
    }
}
