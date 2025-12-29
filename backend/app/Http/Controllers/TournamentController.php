<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\Booking;
use App\Models\Ground;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Str;

class TournamentController extends Controller
{
    // ...existing methods...
    // Organizer: Delete a team from a tournament
    public function deleteTeam($id)
    {
        $team = \App\Models\Team::find($id);
        if (!$team) {
            return response()->json(['error' => 'Team not found'], 404);
        }
        $team->delete();
        return response()->json(['success' => true]);
    }
    // Organizer: Get all tournament bookings made by this user
    public function myTournaments(Request $request)
    {
        $userId = $request->user()->id;
        $bookings = Booking::where('user_id', $userId)
            ->where('purpose', 'tournament')
            ->orderByDesc('date')
            ->orderByDesc('created_at')
            ->get();
        // Attach ground type and futsal name to each booking
        $bookings = $bookings->map(function($b) {
            $arr = $b->toArray();
            $ground = \App\Models\Ground::find($b->ground_id);
            $arr['type'] = $ground ? $ground->type : null;
            $futsal = $b->futsal_id ? \App\Models\Futsal::find($b->futsal_id) : null;
            $arr['futsal_name'] = $futsal ? $futsal->futsal_name : null;
            return $arr;
        });
        return response()->json($bookings);
    }
    // Organizer books a tournament
    public function book(Request $request)
    {
        $validated = $request->validate([
            'ground_id' => 'required|exists:grounds,id',
            'date' => 'required|date',
            'time_slots' => 'required|array',
            'tournament_name' => 'required|string',
            'team_limit' => 'required|integer',
            'prize' => 'nullable|string',
            'entry_fee' => 'required|string',
        ]);

        // Block booking if any tournament booking is pending or accepted for the same ground/date/slot
        $conflict = Booking::where('ground_id', $validated['ground_id'])
            ->where('date', $validated['date'])
            ->whereIn('status', ['pending', 'accepted'])
            ->where(function($q) use ($validated) {
                foreach ($validated['time_slots'] as $slot) {
                    $q->orWhere('time_slot', $slot);
                    $q->orWhereJsonContains('time_slots', $slot);
                }
            })->exists();
        if ($conflict) {
            return response()->json(['error' => 'One or more time slots are already pending or booked for this ground and date.'], 409);
        }

        $ground = Ground::findOrFail($validated['ground_id']);
        $booking = Booking::create([
            'user_id' => $request->user()->id,
            'futsal_id' => $ground->futsal_id,
            'ground_id' => $ground->id,
            'ground_name' => $ground->ground_name,
            'date' => $validated['date'],
            'time_slots' => $validated['time_slots'],
            'purpose' => 'tournament',
            'tournament_name' => $validated['tournament_name'],
            'team_limit' => $validated['team_limit'],
            'prize' => $validated['prize'],
            'entry_fee' => $validated['entry_fee'],
            'status' => 'pending',
        ]);
        return response()->json(['success' => true, 'booking' => $booking]);
    }

    // Owner views all tournament bookings for their futsal
    public function ownerTournaments(Request $request)
    {
        $ownerId = $request->user()->id;
        $bookings = Booking::where('futsal_id', $ownerId)
            ->where('purpose', 'tournament')
            ->orderByDesc('date')
            ->get();

        $bookings = $bookings->map(function($b) {
            $arr = $b->toArray();
            $ground = \App\Models\Ground::find($b->ground_id);
            \Log::info('Booking debug', [
                'booking_id' => $b->id,
                'ground_id' => $b->ground_id,
                'ground_found' => $ground ? true : false,
                'ground_type' => $ground->type ?? null,
                'ground_data' => $ground ? $ground->toArray() : null,
            ]);
            $arr['ground_type'] = $ground ? $ground->type : null;
            return $arr;
        });
        return response()->json($bookings);
    }

    // Owner accepts/rejects a tournament booking
    public function updateStatus($id, Request $request)
    {
        $request->validate(['status' => 'required|in:accepted,rejected']);
        $booking = Booking::findOrFail($id);
        $booking->status = $request->status;
        $booking->save();
        return response()->json(['success' => true, 'booking' => $booking]);
    }

    // Public: Get all accepted tournaments for a futsal
    public function futsalTournaments($futsalId)
    {
        $bookings = Booking::where('futsal_id', $futsalId)
            ->where('purpose', 'tournament')
            ->where('status', 'accepted')
            ->where('date', '>=', now()->toDateString())
            ->orderBy('date')
            ->get();
        return response()->json($bookings);
    }

    // Public: Register a team for a tournament
    public function registerTeam(Request $request)
    {
        $validated = $request->validate([
            'tournament_id' => [
                'required',
                function ($attribute, $value, $fail) {
                    $exists = \App\Models\Booking::where('id', $value)
                        ->where('purpose', 'tournament')
                        ->exists();
                    if (!$exists) {
                        $fail('The selected tournament id is invalid.');
                    }
                },
            ],
            'team_name' => 'required|string',
            'captain_name' => 'required|string',
            'coach_name' => 'nullable|string',
            'contact' => 'required|string|regex:/^[0-9]{10}$/',
            'location' => 'required|string',
        ]);


        // Prevent duplicate registration for same user and tournament
        $userId = $request->user() ? $request->user()->id : $request->input('user_id');
        if ($userId) {
            $userRegistered = \App\Models\Team::where('tournament_id', $validated['tournament_id'])
                ->where('user_id', $userId)
                ->exists();
            if ($userRegistered) {
                return response()->json(['error' => 'You have already registered a team for this tournament.'], 409);
            }
        }
        // Prevent duplicate registration for same team and tournament
        $exists = \App\Models\Team::where('tournament_id', $validated['tournament_id'])
            ->where('team_name', $validated['team_name'])
            ->exists();
        if ($exists) {
            return response()->json(['error' => 'Team already registered for this tournament'], 409);
        }
        $similarTeams = \App\Models\Team::where('tournament_id', $validated['tournament_id'])
            ->get()
            ->filter(function ($team) use ($validated) {
                // Check if team name is similar using Str::contains or Levenshtein distance
                return (
                    Str::contains(Str::lower($validated['team_name']), Str::lower($team->team_name)) ||
                    Str::contains(Str::lower($team->team_name), Str::lower($validated['team_name']))
                ) && Str::lower($validated['captain_name']) === Str::lower($team->captain_name);
            });

        if ($similarTeams->isNotEmpty()) {
            return response()->json([
                'error' => 'A similar team name with the same captain is already registered for this tournament.'
            ], 409);
        }

        $teamData = $validated;
        $teamData['user_id'] = $request->user() ? $request->user()->id : $request->input('user_id');
        $team = \App\Models\Team::create($teamData);
        return response()->json(['success' => true, 'team' => $team], 201);
    }

    // Generate knockout fixtures for a tournament
    public function generateFixtures($tournamentId)
    {
        // Check if fixtures already exist for this tournament
        $existingFixtures = \App\Models\Fixture::where('tournament_id', $tournamentId)->get();
        if ($existingFixtures->count() > 0) {
            // Return existing fixtures, do not generate new ones
            $allFixtures = \App\Models\Fixture::where('tournament_id', $tournamentId)
                ->with(['team1:id,team_name', 'team2:id,team_name'])
                ->get();
            return response()->json(['fixtures' => $allFixtures]);
        }

        $teams = \App\Models\Team::where('tournament_id', $tournamentId)->get();
        if ($teams->count() < 5) {
            return response()->json(['error' => 'At least 5 teams required'], 400);
        }

        $teamIds = $teams->pluck('id')->shuffle()->toArray();
        $fixtures = [];
        $round = 1;

        // Round 1: Pair teams, assign BYE if odd
        $byes = [];
        if (count($teamIds) % 2 !== 0) {
            $byes[] = array_pop($teamIds);
        }
        for ($i = 0; $i < count($teamIds); $i += 2) {
            $fixtures[] = [
                'tournament_id' => $tournamentId,
                'team1_id' => $teamIds[$i],
                'team2_id' => $teamIds[$i+1],
                'round' => $round,
                'pole' => null,
                'match_time' => null, // set schedule empty
                'status' => 'pending',
                'created_at' => now(),
                'updated_at' => now(),
            ];
        }
        // Add BYE as a fixture (team2_id null)
        foreach ($byes as $byeId) {
            $fixtures[] = [
                'tournament_id' => $tournamentId,
                'team1_id' => $byeId,
                'team2_id' => null,
                'round' => $round,
                'pole' => null,
                'match_time' => null, // set schedule empty
                'status' => 'bye',
                'created_at' => now(),
                'updated_at' => now(),
            ];
        }

        // Save fixtures
        \App\Models\Fixture::insert($fixtures);

        $allFixtures = \App\Models\Fixture::where('tournament_id', $tournamentId)
            ->with(['team1:id,team_name', 'team2:id,team_name'])
            ->get();
        return response()->json(['fixtures' => $allFixtures]);
    }

    // Public: Get all teams registered for a tournament (booking)
    public function getTeams($id)
    {
        $teams = \App\Models\Team::where('tournament_id', $id)->get();
        return response()->json($teams);
    }
    // Get all fixtures for a tournament
    public function getFixtures($id)
    {
        $fixtures = \App\Models\Fixture::where('tournament_id', $id)
            ->with(['team1:id,team_name', 'team2:id,team_name'])
            ->get()
            ->map(function($f) {
                return [
                    'id' => $f->id,
                    'team1_id' => $f->team1_id,
                    'team2_id' => $f->team2_id,
                    'team1_name' => $f->team1 ? $f->team1->team_name : null,
                    'team2_name' => $f->team2 ? $f->team2->team_name : null,
                    'winner_id' => $f->winner_id,
                    'round' => $f->round,
                    'pole' => $f->pole,
                    'match_time' => $f->match_time,
                    'status' => $f->status,
                ];
            });
        return response()->json($fixtures);
    }


    // Advance winner for a fixture and generate next round
    public function advanceWinner($fixtureId, $winnerId)
    {
        try {
            $fixture = \App\Models\Fixture::findOrFail($fixtureId);
            if (!in_array($fixture->status, ['pending', 'bye'])) {
                return response()->json(['error' => 'Fixture already completed or not active'], 400);
            }
            // Validate winnerId for normal and BYE fixtures
            if ($fixture->status === 'bye') {
                if ($fixture->team1_id != $winnerId) {
                    return response()->json(['error' => 'Only team1 can be advanced in a BYE fixture'], 400);
                }
            } else {
                if ($fixture->team1_id != $winnerId && $fixture->team2_id != $winnerId) {
                    return response()->json(['error' => 'Winner team is not part of this fixture'], 400);
                }
            }
            // Set winner_id for completed fixture
            $fixture->winner_id = $winnerId;
            $fixture->status = 'completed';
            $fixture->save();

            // Find all fixtures in this round for this tournament
            $roundFixtures = \App\Models\Fixture::where('tournament_id', $fixture->tournament_id)
                ->where('round', $fixture->round)
                ->get();

            // Collect winners from this round (winner_id for completed, team1_id for BYE)
            $winners = [];
            $byeHistory = [];
            foreach ($roundFixtures as $f) {
                if ($f->status === 'completed' && $f->winner_id) {
                    $winners[] = $f->winner_id;
                } elseif ($f->status === 'bye') {
                    $winners[] = $f->team1_id;
                    $byeHistory[] = $f->team1_id;
                }
            }

            // If all fixtures in this round are completed or BYE, generate next round
            $allCompleted = $roundFixtures->every(fn($f) => $f->status === 'completed' || $f->status === 'bye');
            if ($allCompleted && count($winners) > 1) {
                $nextRound = $fixture->round + 1;
                $nextFixtures = [];

                // POLE LOGIC: After round 1, split winners+BYE into two poles
                if ($nextRound === 2) {
                    shuffle($winners);
                    $poleA = array_slice($winners, 0, ceil(count($winners)/2));
                    $poleB = array_slice($winners, ceil(count($winners)/2));
                    foreach ([['poleA', $poleA], ['poleB', $poleB]] as $poleData) {
                        $poleName = $poleData[0];
                        $poleWinners = $poleData[1];
                        $byes = [];
                        if (count($poleWinners) % 2 !== 0) {
                            $byes[] = array_pop($poleWinners);
                        }
                        for ($i = 0; $i < count($poleWinners); $i += 2) {
                            if (isset($poleWinners[$i+1])) {
                                $nextFixtures[] = [
                                    'tournament_id' => $fixture->tournament_id,
                                    'team1_id' => $poleWinners[$i],
                                    'team2_id' => $poleWinners[$i+1],
                                    'round' => $nextRound,
                                    'pole' => $poleName,
                                    'match_time' => now()->addDays($nextRound),
                                    'status' => 'pending',
                                    'created_at' => now(),
                                    'updated_at' => now(),
                                ];
                            }
                        }
                        foreach ($byes as $byeId) {
                            $nextFixtures[] = [
                                'tournament_id' => $fixture->tournament_id,
                                'team1_id' => $byeId,
                                'team2_id' => null,
                                'round' => $nextRound,
                                'pole' => $poleName,
                                'match_time' => now()->addDays($nextRound),
                                'status' => 'bye',
                                'created_at' => now(),
                                'updated_at' => now(),
                            ];
                        }
                    }
                } else {
                    // After round 2, ensure BYE teams play next round
                    $nextWinners = $winners;
                    $byes = [];
                    // If any team had BYE in previous round, match them with a random winner
                    foreach ($byeHistory as $byeTeam) {
                        if (in_array($byeTeam, $nextWinners)) {
                            // Remove BYE team from nextWinners
                            $nextWinners = array_diff($nextWinners, [$byeTeam]);
                            // Pick a random opponent
                            $opponents = array_values($nextWinners);
                            if (count($opponents) > 0) {
                                $opponent = $opponents[array_rand($opponents)];
                                // Remove opponent from nextWinners
                                $nextWinners = array_diff($nextWinners, [$opponent]);
                                $nextFixtures[] = [
                                    'tournament_id' => $fixture->tournament_id,
                                    'team1_id' => $byeTeam,
                                    'team2_id' => $opponent,
                                    'round' => $nextRound,
                                    'pole' => null,
                                    'match_time' => now()->addDays($nextRound),
                                    'status' => 'pending',
                                    'created_at' => now(),
                                    'updated_at' => now(),
                                ];
                            } else {
                                // If no opponent, assign BYE again
                                $byes[] = $byeTeam;
                            }
                        }
                    }
                    // Pair remaining winners
                    $remaining = array_values($nextWinners);
                    if (count($remaining) % 2 !== 0) {
                        $byes[] = array_pop($remaining);
                    }
                    for ($i = 0; $i < count($remaining); $i += 2) {
                        if (isset($remaining[$i+1])) {
                            $nextFixtures[] = [
                                'tournament_id' => $fixture->tournament_id,
                                'team1_id' => $remaining[$i],
                                'team2_id' => $remaining[$i+1],
                                'round' => $nextRound,
                                'pole' => null,
                                'match_time' => now()->addDays($nextRound),
                                'status' => 'pending',
                                'created_at' => now(),
                                'updated_at' => now(),
                            ];
                        }
                    }
                    foreach ($byes as $byeId) {
                        $nextFixtures[] = [
                            'tournament_id' => $fixture->tournament_id,
                            'team1_id' => $byeId,
                            'team2_id' => null,
                            'round' => $nextRound,
                            'pole' => null,
                            'match_time' => now()->addDays($nextRound),
                            'status' => 'bye',
                            'created_at' => now(),
                            'updated_at' => now(),
                        ];
                    }
                }
                \App\Models\Fixture::insert($nextFixtures);
            }

            return response()->json(['success' => true]);
        } catch (\Exception $ex) {
            return response()->json(['error' => $ex->getMessage()], 400);
        }
    }
}