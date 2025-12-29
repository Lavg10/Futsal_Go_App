import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';

class FixturesScreen extends StatefulWidget {
  final int tournamentId;
  const FixturesScreen({Key? key, required this.tournamentId})
    : super(key: key);

  @override
  State<FixturesScreen> createState() => _FixturesScreenState();
}

class _FixturesScreenState extends State<FixturesScreen> {
  List<dynamic> _fixtures = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchFixtures();
  }

  Future<void> _fetchFixtures() async {
    setState(() => _loading = true);
    try {
      final fixtures = await ApiService.fetchFixtures(widget.tournamentId);
      setState(() {
        _fixtures = fixtures;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Future<void> _advanceWinner(int fixtureId, int winnerId) async {
    final currentFixture = _fixtures.firstWhere(
      (f) => f['id'] == fixtureId,
      orElse: () => null,
    );

    if (currentFixture == null) return;

    final isBye = currentFixture['team2_id'] == null;
    final round = currentFixture['round'];

    if (!isBye) {
      final byeFixturesNotAdvanced = _fixtures
          .where(
            (f) =>
                f['round'] == round &&
                f['team2_id'] == null &&
                f['winner_id'] == null,
          )
          .toList();

      if (byeFixturesNotAdvanced.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('⚠️ Please advance BYE fixture first.'),
            backgroundColor: Colors.red.shade600,
          ),
        );
        return;
      }
    }

    try {
      await ApiService.advanceWinner(fixtureId, winnerId);
      await _fetchFixtures();
    } catch (e) {
      String errorMsg = 'Failed to advance winner';
      if (e is Exception && e.toString().contains('Exception:')) {
        final match = RegExp(r'Exception: (.*)').firstMatch(e.toString());
        if (match != null && match.groupCount > 0) {
          errorMsg = match.group(1)!;
        }
      } else if (e is String) {
        errorMsg = e;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(errorMsg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isFinalGame = false;
    Map<String, dynamic>? finalFixture;

    final possibleFinals = _fixtures.where(
      (f) =>
          f['team1_id'] != null &&
          f['team2_id'] != null &&
          (f['status'] == 'pending' || f['status'] == 'completed'),
    );

    if (possibleFinals.length == 1) {
      isFinalGame = true;
      finalFixture = possibleFinals.first;
    }

    // Group all fixtures by round, including BYEs
    final Map<int, List<dynamic>> fixturesByRound = {};
    for (var fixture in _fixtures) {
      final round = fixture['round'];
      fixturesByRound.putIfAbsent(round, () => []);
      fixturesByRound[round]!.add(fixture);
    }

    // Sort rounds ascending
    final sortedRounds = fixturesByRound.keys.toList()..sort();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tournament Fixtures'),
        backgroundColor: Colors.teal.shade700,
        automaticallyImplyLeading: false,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _fixtures.isEmpty
          ? Center(
              child: Text(
                'No fixtures found.',
                style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey),
              ),
            )
          : ListView(
              padding: const EdgeInsets.symmetric(vertical: 12),
              children: [
                for (var round in sortedRounds) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      '🔁 Round $round',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal.shade800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Sort fixtures inside the round: BYEs first, then regular
                  ...[
                    ...fixturesByRound[round]!
                        .where((f) => f['team2_id'] == null)
                        .toList(),
                    ...fixturesByRound[round]!
                        .where((f) => f['team2_id'] != null)
                        .toList(),
                  ].map(
                    (fixture) =>
                        _buildFixtureCard(fixture, isFinalGame, finalFixture),
                  ),

                  const SizedBox(height: 24),
                ],
              ],
            ),
    );
  }

  Widget _buildFixtureCard(
    dynamic fixture,
    bool isFinalGame,
    Map<String, dynamic>? finalFixture,
  ) {
    final isBye = fixture['team2_id'] == null;
    final team1Name = fixture['team1_name'] ?? 'Team #${fixture['team1_id']}';
    final team2Name = fixture['team2_name'] ?? 'Team #${fixture['team2_id']}';
    final pole = fixture['pole'];
    final round = fixture['round'];
    final status = fixture['status'];

    final isPoleFinal =
        round > 1 &&
        (pole == 'poleA' || pole == 'poleB') &&
        status == 'pending' &&
        _fixtures
                .where((f) => f['round'] == round && f['pole'] == pole)
                .length ==
            1;

    String titleText;
    if (isFinalGame && fixture['id'] == finalFixture?['id']) {
      titleText = '🏆 GRAND FINALE: $team1Name vs $team2Name';
    } else if (isPoleFinal) {
      titleText =
          'Pole Final (${pole?.toUpperCase()}): $team1Name vs $team2Name';
    } else if (isBye && pole != null) {
      titleText = 'BYE (${pole?.toUpperCase()}): $team1Name';
    } else if (pole != null) {
      titleText = '${pole?.toUpperCase()}: $team1Name vs $team2Name';
    } else if (isBye) {
      titleText = 'BYE: $team1Name';
    } else {
      titleText = '$team1Name vs $team2Name';
    }

    Color? cardColor;
    if (isPoleFinal) {
      cardColor = Colors.blue.shade50;
    } else {
      if (round == 1) {
        cardColor = const Color.fromARGB(255, 226, 217, 217);
      } else if (round == 2) {
        cardColor = Colors.orange.shade50;
      } else if (round == 3) {
        cardColor = Colors.green.shade50;
      } else if (round == 4) {
        cardColor = const Color.fromARGB(255, 198, 247, 200);
      } else {
        cardColor = null;
      }
    }

    final bool isFinalCard =
        isFinalGame && fixture['id'] == finalFixture?['id'];
    if (isFinalCard) {
      return Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.deepOrange, Colors.orange.shade200],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.orange.withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Text(
                'GRAND FINALE',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                  color: Colors.white,
                  letterSpacing: 2,
                ),
              ),
            ),
          ),
          Card(
            margin: const EdgeInsets.all(12),
            elevation: 10,
            color: Colors.orange.shade100,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: Colors.deepOrange, width: 2),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.emoji_events,
                        color: Colors.deepOrange,
                        size: 32,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          titleText,
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold,
                            fontSize: 26,
                            color: Colors.deepOrange,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Round $round • Status: $status',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      color: Colors.deepOrange.shade700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (status == 'pending')
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepOrange,
                            foregroundColor: Colors.white,
                            textStyle: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onPressed: () => _advanceWinner(
                            fixture['id'],
                            fixture['team1_id'],
                          ),
                          child: Text('Advance $team1Name'),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepOrange,
                            foregroundColor: Colors.white,
                            textStyle: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onPressed: () => _advanceWinner(
                            fixture['id'],
                            fixture['team2_id'],
                          ),
                          child: Text('Advance $team2Name'),
                        ),
                      ],
                    ),
                  if (status == 'completed')
                    Padding(
                      padding: const EdgeInsets.only(top: 6.0),
                      child: Text(
                        'Scheduled: ${fixture['scheduled_at']}',
                        style: const TextStyle(
                          color: Colors.teal,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 2,
      color: cardColor,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titleText,
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold,
                fontSize: isPoleFinal ? 18 : 16,
                color: isPoleFinal ? Colors.blue.shade700 : null,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              'Round $round • Status: $status${pole != null ? ' • Pole: ${pole.toUpperCase()}' : ''}',
              style: GoogleFonts.poppins(fontSize: 14),
            ),
            const SizedBox(height: 8),
            // SCHEDULE BUTTON AND DISPLAY
            if (status == 'pending')
              Row(
                children: [
                  Expanded(child: Container()),
                  ElevatedButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.now(),
                        );
                        if (time != null) {
                          final matchTime = DateTime(
                            picked.year,
                            picked.month,
                            picked.day,
                            time.hour,
                            time.minute,
                          ).toIso8601String();
                          // Call your API
                          final success = await ApiService.setMatchSchedule(
                            fixture['id'],
                            matchTime,
                          );
                          if (success) {
                            setState(() {
                              fixture['match_time'] = matchTime;
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Schedule set!')),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Failed to set schedule'),
                              ),
                            );
                          }
                        }
                      }
                    },
                    child: const Icon(Icons.schedule),
                  ),
                ],
              ),
            if (fixture['match_time'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 6.0),
                child: Text(
                  'Scheduled: ${fixture['match_time']}',
                  style: const TextStyle(
                    color: Colors.teal,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            if (status == 'pending' && !isBye)
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  ElevatedButton(
                    onPressed: () =>
                        _advanceWinner(fixture['id'], fixture['team1_id']),
                    child: Text(
                      'Advance $team1Name',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () =>
                        _advanceWinner(fixture['id'], fixture['team2_id']),
                    child: Text(
                      'Advance $team2Name',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            if (status == 'bye' && isBye)
              ElevatedButton(
                onPressed: () =>
                    _advanceWinner(fixture['id'], fixture['team1_id']),
                child: Text('Advance $team1Name (BYE)'),
              ),
            if (status == 'completed' && !isBye) ...[
              const SizedBox(height: 8),
              Builder(
                builder: (context) {
                  String winnerName = '(unknown)';
                  if (fixture['winner_id'] == fixture['team1_id']) {
                    winnerName = team1Name;
                  } else if (fixture['winner_id'] == fixture['team2_id']) {
                    winnerName = team2Name;
                  }
                  return Text(
                    'Winner: $winnerName',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
