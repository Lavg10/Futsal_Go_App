import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import 'fixtures_screen.dart';

class RegisteredTeamsScreen extends StatefulWidget {
  const RegisteredTeamsScreen({Key? key}) : super(key: key);

  @override
  State<RegisteredTeamsScreen> createState() => _RegisteredTeamsScreenState();
}

class _RegisteredTeamsScreenState extends State<RegisteredTeamsScreen> {
  Future<void> _generateFixtures(int tournamentId) async {
    try {
      await ApiService.generateFixtures(tournamentId);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Fixtures generated!')));
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => FixturesScreen(tournamentId: tournamentId),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to generate fixtures: $e')),
      );
    }
  }

  List<dynamic> _tournaments = [];
  List<dynamic> _teams = [];
  bool _loadingTournaments = true;
  bool _loadingTeams = false;
  int? _selectedTournamentId;

  @override
  void initState() {
    super.initState();
    _fetchTournaments();
  }

  Future<void> _fetchTournaments() async {
    setState(() => _loadingTournaments = true);
    try {
      final tournaments = await ApiService.fetchOrganizerTournamentHistory();
      setState(() {
        _tournaments = tournaments;
        _loadingTournaments = false;
      });
    } catch (e) {
      setState(() => _loadingTournaments = false);
    }
  }

  Future<void> _fetchTeams(int tournamentId) async {
    setState(() {
      _loadingTeams = true;
      _selectedTournamentId = tournamentId;
      _teams = [];
    });
    try {
      final teams = await ApiService.fetchTeamsForTournament(tournamentId);
      setState(() {
        _teams = teams;
        _loadingTeams = false;
      });
    } catch (e) {
      setState(() => _loadingTeams = false);
    }
  }

  Future<void> _deleteTeam(int teamId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Team'),
        content: const Text(
          'Are you sure you want to remove this team from the tournament?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      final success = await ApiService.deleteTeam(teamId);
      if (success) {
        setState(() {
          _teams.removeWhere((t) => t['id'] == teamId);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Team deleted successfully.')),
        );
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Failed to delete team.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final headlineStyle = GoogleFonts.poppins(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      color: Colors.teal.shade800,
    );

    final subtitleStyle = GoogleFonts.poppins(
      fontSize: 14,
      color: Colors.grey.shade600,
      fontWeight: FontWeight.w400,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Registered Teams'),
        backgroundColor: const Color.fromARGB(255, 221, 231, 230),
        elevation: 2,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _loadingTournaments
            ? const Center(child: CircularProgressIndicator())
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Select a Tournament:', style: headlineStyle),
                  const SizedBox(height: 12),
                  Expanded(
                    flex: 1,
                    child: ListView.builder(
                      itemCount: _tournaments.length,
                      itemBuilder: (context, i) {
                        final t = _tournaments[i];
                        final selected = _selectedTournamentId == t['id'];
                        return Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: selected
                                ? BorderSide(
                                    color: Colors.teal.shade400,
                                    width: 2,
                                  )
                                : BorderSide.none,
                          ),
                          elevation: selected ? 6 : 2,
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            leading: Icon(
                              Icons.emoji_events,
                              color: Colors.teal.shade600,
                            ),
                            title: Text(
                              t['tournament_name'] ?? '-',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'Date: ${t['date'] ?? '-'}',
                              style: subtitleStyle,
                            ),
                            trailing: Icon(
                              Icons.arrow_forward_ios,
                              size: 16,
                              color: Colors.teal,
                            ),
                            selected: selected,
                            onTap: () => _fetchTeams(t['id']),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_loadingTeams)
                    const Center(child: CircularProgressIndicator())
                  else if (_selectedTournamentId != null)
                    Expanded(
                      flex: 2,
                      child: _teams.isEmpty
                          ? Center(
                              child: Text(
                                'No teams registered for this tournament.',
                                style: GoogleFonts.poppins(
                                  color: Colors.grey,
                                  fontSize: 16,
                                ),
                              ),
                            )
                          : SingleChildScrollView(
                              child: Column(
                                children: [
                                  Card(
                                    elevation: 3,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: DataTable(
                                        headingRowColor:
                                            MaterialStateProperty.resolveWith(
                                              (states) => Colors.teal.shade100,
                                            ),
                                        columnSpacing: 24,
                                        dataRowHeight: 60,
                                        headingTextStyle: GoogleFonts.poppins(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black87,
                                        ),
                                        dataTextStyle: GoogleFonts.poppins(
                                          fontSize: 14,
                                        ),
                                        columns: const [
                                          DataColumn(label: Text('Team Name')),
                                          DataColumn(label: Text('Captain')),
                                          DataColumn(label: Text('Phone')),
                                          DataColumn(label: Text('Coach')),
                                          DataColumn(label: Text('Location')),
                                          DataColumn(label: Text('')),
                                        ],
                                        rows: _teams.map((team) {
                                          return DataRow(
                                            cells: [
                                              DataCell(
                                                Text(team['team_name'] ?? '-'),
                                              ),
                                              DataCell(
                                                Text(
                                                  team['captain_name'] ?? '-',
                                                ),
                                              ),
                                              DataCell(
                                                Text(team['contact'] ?? '-'),
                                              ),
                                              DataCell(
                                                Text(team['coach_name'] ?? '-'),
                                              ),
                                              DataCell(
                                                Text(team['location'] ?? '-'),
                                              ),
                                              DataCell(
                                                IconButton(
                                                  icon: const Icon(
                                                    Icons.delete,
                                                    color: Colors.red,
                                                  ),
                                                  tooltip: 'Delete Team',
                                                  onPressed: () =>
                                                      _deleteTeam(team['id']),
                                                ),
                                              ),
                                            ],
                                          );
                                        }).toList(),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  ElevatedButton.icon(
                                    icon: const Icon(Icons.sports_soccer),
                                    label: const Text(
                                      'Generate Knockout Fixtures',
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.teal,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24,
                                        vertical: 16,
                                      ),
                                    ),
                                    onPressed: () {
                                      if (_selectedTournamentId != null) {
                                        if (_teams.length < 5) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'At least 5 teams required to generate fixtures.',
                                              ),
                                            ),
                                          );
                                        } else {
                                          _generateFixtures(
                                            _selectedTournamentId!,
                                          );
                                        }
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                    ),
                ],
              ),
      ),
    );
  }
}
