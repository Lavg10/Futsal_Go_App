<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\Booking;
use Illuminate\Support\Facades\Auth;

class OwnerBookingController extends Controller
{
    // List all bookings for the owner's futsal
    public function index(Request $request)
    {
        // If using auth, get futsal_id from user, else from query param
        $ownerId = $request->user()->id ?? $request->query('futsal_id');
        $bookings = Booking::where('futsal_id', $ownerId)
            ->with('user:id,name')
            ->orderBy('date', 'desc')
            ->get();
        $bookings = $bookings->map(function($b) {
            $arr = $b->toArray();
            $arr['user_name'] = isset($b->user) ? ($b->user->name ?? '') : '';
            return $arr;
        });
        return response()->json($bookings);
    }

    // Accept or reject a booking
    public function updateStatus(Request $request, $id)
    {
        $request->validate(['status' => 'required|in:accepted,rejected']);
        $booking = Booking::findOrFail($id);
        // Only check for conflicts if accepting
        if ($request->status === 'accepted') {
            $groundId = $booking->ground_id;
            $date = $booking->date;
            // For tournament: check all time_slots, for normal: check time_slot
            $conflictQuery = Booking::where('ground_id', $groundId)
                ->where('date', $date)
                ->where('status', 'accepted')
                ->where('id', '!=', $booking->id);
            if ($booking->purpose === 'tournament' && is_array($booking->time_slots)) {
                $conflictQuery->where(function($q) use ($booking) {
                    foreach ($booking->time_slots as $slot) {
                        $q->orWhereJsonContains('time_slots', $slot);
                    }
                });
            } else {
                $conflictQuery->where(function($q) use ($booking) {
                    $q->where('time_slot', $booking->time_slot);
                    // Also check for tournaments that overlap this slot
                    $q->orWhereJsonContains('time_slots', $booking->time_slot);
                });
            }
            $conflict = $conflictQuery->exists();
            if ($conflict) {
                return response()->json(['error' => 'This time slot is already accepted for this ground and date.'], 409);
            }

            // Auto-reject all other pending bookings for the same slot(s)
            $pendingQuery = Booking::where('ground_id', $groundId)
                ->where('date', $date)
                ->where('status', 'pending')
                ->where('id', '!=', $booking->id);
            if ($booking->purpose === 'tournament' && is_array($booking->time_slots)) {
                $pendingQuery->where(function($q) use ($booking) {
                    foreach ($booking->time_slots as $slot) {
                        $q->orWhere('time_slot', $slot);
                        $q->orWhereJsonContains('time_slots', $slot);
                    }
                });
            } else {
                $pendingQuery->where(function($q) use ($booking) {
                    $q->where('time_slot', $booking->time_slot);
                    $q->orWhereJsonContains('time_slots', $booking->time_slot);
                });
            }
            $pendingQuery->update(['status' => 'rejected']);
        }
        $booking->status = $request->status;
        $booking->save();
        return response()->json(['success' => true, 'booking' => $booking]);
    }
}
