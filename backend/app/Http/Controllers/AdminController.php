<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\User;

class AdminController extends Controller
{
    // Get all users
    public function getAllUsers(Request $request)
    {
        // Optionally, check if the user is admin
        // if ($request->user()->role !== 'admin') {
        //     return response()->json(['error' => 'Unauthorized'], 403);
        // }
        $users = User::all();
        $users->transform(function ($user) {
            if ($user->role === 'owner') {
                $user->avg_ratings = $user->ratings()->avg('rating');
            }
            return $user;
        });
        return $users;
    }

    // Delete a user
    public function deleteUser($id)
    {
        $user = User::find($id);
        if (!$user) {
            return response()->json(['error' => 'User not found'], 404);
        }
        $user->delete();
        return response()->json(['success' => true]);
    }

    // Get all bookings
    public function getAllBookings() {
        return \App\Models\Booking::with('user', 'ground')->orderBy('created_at', 'desc')->get();
    }
}
