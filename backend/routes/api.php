<?php
    // Add this route for API email verification (fixes Route [verification.verify] not defined)
use Illuminate\Support\Facades\URL;
use Illuminate\Support\Facades\Route as RouteFacade;
Route::get('/email/verify/{id}/{hash}', function (\Illuminate\Http\Request $request, $id, $hash) {
    $user = \App\Models\User::findOrFail($id);
    if (! hash_equals((string) $hash, sha1($user->getEmailForVerification()))) {
        return response()->json(['message' => 'Invalid verification link.'], 400);
    }
    if (! $user->hasVerifiedEmail()) {
        $user->markEmailAsVerified();
    }
    return response()->json(['message' => 'Email verified!']);
})->name('verification.verify');
//futsal recomend
use App\Http\Controllers\RecommendationController;
Route::middleware('auth:sanctum')->get('/recommend/futsals', [RecommendationController::class, 'recommend']);
// Rating endpoints
use App\Http\Controllers\RatingController;
Route::middleware('auth:sanctum')->group(function() {
    // Route::post('/users/{user}/rate', [RatingController::class, 'rate']);
 
Route::post('/users/{user}/rate', [RatingController::class, 'rate'])->withoutMiddleware(['throttle:api']);
    Route::get('/users/{user}/average-rating', [RatingController::class, 'average']);
    Route::get('/users/{user}/my-rating', [RatingController::class, 'myRating']);
});
// Get all teams for a tournament (booking)


use App\Http\Controllers\HaversineController;
use App\Http\Controllers\TournamentController;
use App\Http\Controllers\AdminController;
// Tournament endpoints
Route::middleware('auth:sanctum')->post('/tournaments/book', [TournamentController::class, 'book']);
Route::middleware('auth:sanctum')->get('/owner/tournaments', [TournamentController::class, 'ownerTournaments']);
Route::middleware('auth:sanctum')->put('/tournaments/{id}/status', [TournamentController::class, 'updateStatus']);
Route::get('/futsals/{id}/tournaments', [TournamentController::class, 'futsalTournaments']);
// Team registration endpoint (public for now)
Route::post('/tournaments/register', [TournamentController::class, 'registerTeam']);

Route::get('/tournaments/{id}/teams', [App\Http\Controllers\TournamentController::class, 'getTeams']);
Route::middleware('auth:sanctum')->delete('/teams/{id}', [App\Http\Controllers\TournamentController::class, 'deleteTeam']);
Route::post('/tournaments/{id}/generate-fixtures', [App\Http\Controllers\TournamentController::class, 'generateFixtures']);
Route::get('/tournaments/{id}/fixtures', [App\Http\Controllers\TournamentController::class, 'getFixtures']);
Route::post('/fixtures/{id}/advance/{winnerId}', [App\Http\Controllers\TournamentController::class, 'advanceWinner']);
// Owner booking management
Route::get('/owner/bookings', [\App\Http\Controllers\OwnerBookingController::class, 'index']);
Route::patch('/owner/bookings/{id}/status', [\App\Http\Controllers\OwnerBookingController::class, 'updateStatus']);


// Public booking endpoints (book requires auth)
Route::middleware('auth:sanctum')->post('/public/grounds/{ground_id}/book', [\App\Http\Controllers\PublicBookingController::class, 'book']);

Route::get('/public/grounds/{ground_id}/bookings', [\App\Http\Controllers\PublicBookingController::class, 'getBookings']);
Route::get('/public/grounds/{ground_id}/tournaments', [\App\Http\Controllers\PublicBookingController::class, 'getTournaments']);


// Public endpoints for user dashboard (no auth required)
Route::get('/public/futsals', [\App\Http\Controllers\PublicFutsalController::class, 'index']);
Route::get('/public/futsals/{id}/grounds', [\App\Http\Controllers\PublicFutsalController::class, 'grounds']);

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\AuthController;

use App\Http\Controllers\GroundController;
use App\Http\Controllers\BookingController;
use App\Http\Controllers\UploadController;


Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);
Route::middleware('auth:sanctum')->post('/logout', [AuthController::class, 'logout']);

// Email verification routes
use Illuminate\Foundation\Auth\EmailVerificationRequest;
Route::middleware('auth:sanctum')->get('/email/verify', function (Request $request) {
    return $request->user()->hasVerifiedEmail()
        ? response()->json(['verified' => true])
        : response()->json(['verified' => false]);
});
Route::middleware('auth:sanctum')->post('/email/verification-notification', function (Request $request) {
    $request->user()->sendEmailVerificationNotification();
    return response()->json(['message' => 'Verification link sent!']);
});
// Protected route example
Route::middleware('auth:sanctum')->get('/user', function (Request $request) {
    return $request->user();
});
// Route::middleware('auth:sanctum')->prefix('owner')->group(function(){
//     Route::get('/futsal', [FutsalController::class,'me']);
//     Route::get('/futsal/grounds', [GroundController::class,'index']);
//     Route::post('/futsal/grounds', [GroundController::class,'store']);
//     Route::put('/futsal/grounds/{ground}', [GroundController::class,'update']);
//     Route::get('/bookings', [BookingController::class,'index']);
//     Route::put('/bookings/{booking}', [BookingController::class,'update']);
// });
// Protect sensitive routes with 'verified' middleware
Route::middleware(['auth:sanctum', 'verified'])->group(function () {
    Route::get('/organizer/tournaments', [App\Http\Controllers\TournamentController::class, 'myTournaments']);
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::get('/grounds', [GroundController::class, 'index']);
    Route::post('/grounds', [GroundController::class, 'store']);
    Route::put('/grounds/{id}', [GroundController::class, 'update']);
    Route::post('/bookings', [BookingController::class, 'store']);
    Route::get('/bookings/{status}', [BookingController::class, 'index']);
    Route::put('/bookings/{id}/status', [BookingController::class, 'updateStatus']);
    Route::get('/tournaments/upcoming', [BookingController::class, 'upcomingTournaments']);
    // User booking history (recent first)
    Route::get('/user/bookings/history', [BookingController::class, 'userHistory']);
    Route::post('/calculate-distance', [HaversineController::class, 'haversine']);
    Route::post('/upload', [UploadController::class, 'upload']);
    Route::get('/admin/users', [AdminController::class, 'getAllUsers']);
    Route::delete('/admin/users/{id}', [AdminController::class, 'deleteUser']);
    // Admin: Get all bookings
    Route::get('/admin/bookings', [App\Http\Controllers\AdminController::class, 'getAllBookings']);
});

use App\Http\Controllers\MatchController;

Route::middleware(['auth:sanctum'])->group(function () {
    // ...existing routes...
    Route::post('/matches/{id}/schedule', [MatchController::class, 'setSchedule']);
    Route::post('/matches/{id}/score', [MatchController::class, 'setScoreAndAdvance']);
    Route::get('/tournaments/{tournament_id}/matches', [MatchController::class, 'getTournamentMatches']);
});
