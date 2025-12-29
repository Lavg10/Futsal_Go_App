// import 'package:flutter/material.dart';
// import '../services/api_service.dart';
// import 'fixtureview_screen.dart';

// class UserTournamentHistoryScreen extends StatefulWidget {
//   const UserTournamentHistoryScreen({Key? key}) : super(key: key);

//   @override
//   State<UserTournamentHistoryScreen> createState() => _UserTournamentHistoryScreenState();
// }

// class _UserTournamentHistoryScreenState extends State<UserTournamentHistoryScreen> {
//   List<dynamic> _tournaments = [];
//   bool _loading = true;
//   Map<int, List<dynamic>> _teamsByTournament = {};
//   Set<int> _expandedTeams = {};

//   @override
//   void initState() {
//     super.initState();
//     _fetchUserTournaments();
//   }

//   Future<void> _fetchUserTournaments() async {
//     setState(() => _loading = true);
//     try {
//       final tournaments = await ApiService.fetchUserBookingHistory();
//       setState(() {
//         _tournaments = tournaments.where((b) => b['purpose'] == 'tournament').toList();
//         _loading = false;
//       });
//     } catch (e) {
//       setState(() {
//         _tournaments = [];
//         _loading = false;
//       });
//     }
//   }

//   Future<void> _fetchTeams(int tournamentId) async {
//     if (_teamsByTournament.containsKey(tournamentId)) return;
//     final teams = await ApiService.fetchTeamsForTournament(tournamentId);
//     setState(() {
//       _teamsByTournament[tournamentId] = teams;
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text('My Tournament Registrations')),
//       body: _loading
//           ? const Center(child: CircularProgressIndicator())
//           : _tournaments.isEmpty
//               ? const Center(child: Text('No tournament registrations found.'))
//               : ListView.builder(
//                   itemCount: _tournaments.length,
//                   itemBuilder: (context, idx) {
//                     final t = _tournaments[idx];
//                     final tournamentId = t['tournament_id'] ?? t['id'];
//                     return Card(
//                       margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
//                       child: Padding(
//                         padding: const EdgeInsets.all(16.0),
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text(
//                               t['tournament_name'] ?? '-',
//                               style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
//                             ),
//                             const SizedBox(height: 8),
//                             Text('Ground: ${t['ground_name'] ?? t['groundName'] ?? '-'}'),
//                             Text('Date: ${t['date'] ?? '-'}'),
//                             Text('Teams Limit: ${t['team_limit'] ?? '-'}'),
//                             Text('Prize: ${t['prize'] ?? '-'}'),
//                             Text('Entry Fee: ${t['entry_fee'] ?? '-'}'),
//                             const SizedBox(height: 14),
//                             Row(
//                               children: [
//                                 ElevatedButton.icon(
//                                   icon: const Icon(Icons.sports_soccer),
//                                   label: const Text('View Fixtures'),
//                                   style: ElevatedButton.styleFrom(
//                                     backgroundColor: Colors.teal,
//                                     foregroundColor: Colors.white,
//                                   ),
//                                   onPressed: tournamentId == null
//                                       ? null
//                                       : () {
//                                           Navigator.of(context).push(
//                                             MaterialPageRoute(
//                                               builder: (_) => FixtureViewScreen(tournamentId: tournamentId),
//                                             ),
//                                           );
//                                         },
//                                 ),
//                                 const SizedBox(width: 12),
//                                 ElevatedButton.icon(
//                                   icon: const Icon(Icons.group),
//                                   label: const Text('Show Teams'),
//                                   style: ElevatedButton.styleFrom(
//                                     backgroundColor: Colors.blueGrey,
//                                     foregroundColor: Colors.white,
//                                   ),
//                                   onPressed: tournamentId == null
//                                       ? null
//                                       : () async {
//                                           await _fetchTeams(tournamentId);
//                                           setState(() {
//                                             if (_expandedTeams.contains(tournamentId)) {
//                                               _expandedTeams.remove(tournamentId);
//                                             } else {
//                                               _expandedTeams.add(tournamentId);
//                                             }
//                                           });
//                                         },
//                                 ),
//                               ],
//                             ),
//                             if (_expandedTeams.contains(tournamentId))
//                               _teamsByTournament[tournamentId] == null
//                                   ? const Padding(
//                                       padding: EdgeInsets.all(8.0),
//                                       child: CircularProgressIndicator(),
//                                     )
//                                   : Column(
//                                       crossAxisAlignment: CrossAxisAlignment.start,
//                                       children: [
//                                         const SizedBox(height: 10),
//                                         const Text('Registered Teams:', style: TextStyle(fontWeight: FontWeight.bold)),
//                                         ..._teamsByTournament[tournamentId]!.map((team) => Padding(
//                                               padding: const EdgeInsets.symmetric(vertical: 4.0),
//                                               child: Text('• ${team['team_name']} (Captain: ${team['captain_name']})'),
//                                             )),
//                                         if (_teamsByTournament[tournamentId]!.isEmpty)
//                                           const Text('No teams registered yet.'),
//                                       ],
//                                     ),
//                           ],
//                         ),
//                       ),
//                     );
//                   },
//                 ),
//     );
//   }
// }
