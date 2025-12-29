import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';

class FixtureViewScreen extends StatefulWidget {
  final int tournamentId;
  const FixtureViewScreen({Key? key, required this.tournamentId})
    : super(key: key);

  @override
  State<FixtureViewScreen> createState() => _FixtureViewScreenState();
}

class _FixtureViewScreenState extends State<FixtureViewScreen> {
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

  @override
  Widget build(BuildContext context) {
    final Map<int, List<dynamic>> groupedByRound = {};

    for (var fixture in _fixtures) {
      int round = fixture['round'];
      groupedByRound.putIfAbsent(round, () => []);
      groupedByRound[round]!.add(fixture);
    }

    final sortedRounds = groupedByRound.keys.toList()..sort();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Tournament Fixtures',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.teal,
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _fixtures.isEmpty
          ? Center(
              child: Text(
                'No fixtures available.',
                style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: sortedRounds.length,
              itemBuilder: (context, index) {
                final round = sortedRounds[index];
                final fixtures = groupedByRound[round]!;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🔁 Round $round',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal.shade800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...fixtures
                        .map((fixture) => _buildFixtureCard(fixture))
                        .toList(),
                    const SizedBox(height: 16),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildFixtureCard(dynamic fixture) {
    final isBye = fixture['team2_id'] == null;
    final team1 = fixture['team1_name'] ?? 'Team #${fixture['team1_id']}';
    final team2 = fixture['team2_name'] ?? 'Team #${fixture['team2_id']}';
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

    String title;
    if (isPoleFinal) {
      title = 'Pole Final (${pole?.toUpperCase()}): $team1 vs $team2';
    } else if (isBye && pole != null) {
      title = 'BYE (${pole?.toUpperCase()}): $team1';
    } else if (pole != null) {
      title = '${pole?.toUpperCase()}: $team1 vs $team2';
    } else if (isBye) {
      title = 'BYE: $team1';
    } else {
      title = '$team1 vs $team2';
    }

    final bgColor = isPoleFinal
        ? Colors.blue.shade50
        : round == 1
        ? const Color.fromARGB(255, 240, 240, 240)
        : round == 2
        ? Colors.orange.shade50
        : round == 3
        ? Colors.green.shade50
        : Colors.grey.shade100;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 3,
      color: bgColor,
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Round $round • Status: $status${pole != null ? ' • Pole: ${pole.toUpperCase()}' : ''}',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            if (status == 'completed' && !isBye) ...[
              const SizedBox(height: 8),
              Builder(
                builder: (context) {
                  String winner = '(Unknown)';
                  if (fixture['winner_id'] == fixture['team1_id']) {
                    winner = team1;
                  } else if (fixture['winner_id'] == fixture['team2_id']) {
                    winner = team2;
                  }
                  return Text(
                    '🏅 Winner: $winner',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.green.shade700,
                    ),
                  );
                },
              ),
            ],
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
          ],
        ),
      ),
    );
  }
}
