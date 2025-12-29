import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../services/auth_service.dart';
import 'create_tournament_screen.dart';
import 'registered_teams_screen.dart';
import '../services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OrganizerDashboard extends StatefulWidget {
  const OrganizerDashboard({Key? key}) : super(key: key);

  @override
  State<OrganizerDashboard> createState() => _OrganizerDashboardState();
}

class _OrganizerDashboardState extends State<OrganizerDashboard> {
  String? organizerName;
  bool _historyLoading = false;
  List<dynamic> _tournamentHistory = [];
  final AuthService authService = AuthService();
  bool _locationChecked = false;
  String? _locationError;

  @override
  void initState() {
    super.initState();
    _checkLocation();
    _loadOrganizerName();
  }

  Future<void> _loadOrganizerName() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      organizerName = prefs.getString('name') ?? '';
    });
  }

  Future<void> _checkLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) await Geolocator.openLocationSettings();
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        setState(() {
          _locationError =
              'Location permission denied. Please enable location.';
        });
        return;
      }
      setState(() {
        _locationChecked = true;
        _locationError = null;
      });
    } catch (e) {
      setState(() {
        _locationError = 'Failed to check location: $e';
      });
    }
  }

  Future<void> _showLogoutConfirmation(BuildContext context) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirm Logout'),
          content: const Text('Do you really want to log out?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('No'),
            ),
            TextButton(
              onPressed: () async {
                try {
                  await authService.logout();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Logged out successfully')),
                  );
                  Navigator.of(context).pushReplacementNamed('/login');
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Logout failed')),
                  );
                }
              },
              child: const Text('Yes'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showTournamentHistoryDialog() async {
    if (!mounted) return;
    setState(() => _historyLoading = true);
    try {
      final history = await ApiService.fetchOrganizerTournamentHistory();
      if (!mounted) return;
      setState(() {
        _tournamentHistory = history;
        _historyLoading = false;
      });
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: Colors.white,
          title: const Text(
            'My Tournament Bookings',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 22,
              color: Colors.teal,
            ),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: _tournamentHistory.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text(
                      'No tournament bookings yet.',
                      style: TextStyle(fontSize: 16, color: Colors.black54),
                    ),
                  )
                : SizedBox(
                    width: 350,
                    height: 400,
                    child: ListView.builder(
                      itemCount: _tournamentHistory.length,
                      itemBuilder: (context, i) {
                        final t = _tournamentHistory[i];
                        final status = (t['status'] ?? '')
                            .toString()
                            .toLowerCase();
                        Color statusColor = Colors.grey;
                        if (status == 'pending') statusColor = Colors.orange;
                        if (status == 'accepted') statusColor = Colors.green;
                        if (status == 'rejected') statusColor = Colors.red;
                        return Container(
                          margin: const EdgeInsets.symmetric(vertical: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.grey[50],
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.1),
                                blurRadius: 6,
                                offset: const Offset(0, 3),
                              ),
                            ],
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '🏆 ${t['tournament_name'] ?? '-'}',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '📍 Ground: ${t['ground_name'] ?? '-'}${(t['type'] != null && t['type'].toString().isNotEmpty) ? ' (${t['type']})' : ''}',
                              ),
                              Text('📅 Date: ${t['date'] ?? '-'}'),
                              Text(
                                '🕒 Time: ${(t['time_slots'] as List?)?.join(", ") ?? '-'}',
                              ),
                              Text('👥 Teams: ${t['team_limit'] ?? '-'}'),
                              Text('💰 Prize: ${t['prize'] ?? '-'}'),
                              Text('🎫 Entry Fee: ${t['entry_fee'] ?? '-'}'),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.verified,
                                    size: 18,
                                    color: Colors.black45,
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: statusColor.withOpacity(0.1),
                                      border: Border.all(color: statusColor),
                                      borderRadius: BorderRadius.circular(30),
                                    ),
                                    child: Text(
                                      t['status'].toString().toUpperCase(),
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: statusColor,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              // const SizedBox(height: 10),
                              // FutureBuilder<List<dynamic>>(
                              //   future: ApiService.fetchTeamsForTournament(
                              //     t['id'],
                              //   ),
                              //   builder: (context, snapshot) {
                              //     if (snapshot.connectionState ==
                              //         ConnectionState.waiting) {
                              //       return const Padding(
                              //         padding: EdgeInsets.symmetric(
                              //           vertical: 8,
                              //         ),
                              //         child: CircularProgressIndicator(),
                              //       );
                              //     } else if (snapshot.hasError) {
                              //       return const Text(
                              //         'Failed to load teams',
                              //         style: TextStyle(color: Colors.red),
                              //       );
                              //     } else if (snapshot.data == null ||
                              //         snapshot.data!.isEmpty) {
                              //       return const Text(
                              //         'No teams registered yet.',
                              //         style: TextStyle(color: Colors.grey),
                              //       );
                              //     } else {
                              //       return Column(
                              //         crossAxisAlignment:
                              //             CrossAxisAlignment.start,
                              //         children: [
                              //           const Text(
                              //             'Registered Teams:',
                              //             style: TextStyle(
                              //               fontWeight: FontWeight.bold,
                              //             ),
                              //           ),
                              //           ...snapshot.data!.map(
                              //             (team) => Padding(
                              //               padding: const EdgeInsets.symmetric(
                              //                 vertical: 2,
                              //               ),
                              //               child: Text(
                              //                 '• ${team['team_name']} (Captain: ${team['captain_name']})',
                              //               ),
                              //             ),
                              //           ),
                              //         ],
                              //       );
                              //     }
                              //   },
                              // ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close', style: TextStyle(color: Colors.teal)),
            ),
          ],
        ),
      );
    } catch (e) {
      print('[ERROR] Failed to load tournament bookings: ${e.toString()}');
      if (!mounted) return;
      setState(() => _historyLoading = false);
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Error'),
          content: Text(
            'Failed to load tournament bookings.\n\nError: ${e.toString()}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_locationChecked || _locationError != null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.teal.shade600,
          title: Text(
            (organizerName != null && organizerName!.isNotEmpty)
                ? organizerName!
                : ' Dashboard',
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Logout',
              onPressed: () => _showLogoutConfirmation(context),
            ),
          ],
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.location_off, size: 80, color: Colors.red),
                const SizedBox(height: 20),
                Text(
                  _locationError ?? 'Checking location...',
                  style: const TextStyle(fontSize: 18, color: Colors.red),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  icon: const Icon(Icons.location_searching),
                  onPressed: _checkLocation,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade600,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  label: const Text(
                    'Turn On Location',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        backgroundColor: Colors.teal.shade600,
        elevation: 0,

        title: Text(
          (organizerName != null && organizerName!.isNotEmpty)
              ? organizerName!
              : ' Dashboard',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'My Tournament Bookings',
            onPressed: _historyLoading ? null : _showTournamentHistoryDialog,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () => _showLogoutConfirmation(context),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
            padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12.withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.emoji_events, size: 70, color: Colors.teal),
                const SizedBox(height: 20),
                const Text(
                  'Welcome, Organizer!',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Ready to create your next big tournament?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: Colors.black54),
                ),
                const SizedBox(height: 30),
                ElevatedButton.icon(
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text(
                    'Create Tournament',
                    style: TextStyle(fontSize: 16),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade600,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 40,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    elevation: 3,
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CreateTournamentScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  icon: const Icon(Icons.groups),
                  label: const Text(
                    'View Registered Teams',
                    style: TextStyle(fontSize: 16),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade400,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 24,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    elevation: 2,
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const RegisteredTeamsScreen(),
                      ),
                    );
                  },
                ),
                // ElevatedButton.icon(
                //   icon: const Icon(Icons.add_circle_outline),
                //   label: const Text(
                //     'Tournament Booking',
                //     style: TextStyle(fontSize: 16),
                //   ),

                //   style: ElevatedButton.styleFrom(
                //     backgroundColor: Colors.teal.shade600,
                //     padding: const EdgeInsets.symmetric(
                //       horizontal: 32,
                //       vertical: 40,
                //     ),
                //     shape: RoundedRectangleBorder(
                //       borderRadius: BorderRadius.circular(30),
                //     ),
                //     elevation: 3,
                //   ),
                //   onPressed: () {
                //     Navigator.push(
                //       context,
                //       MaterialPageRoute(
                //         builder: (_) => const CreateTournamentScreen(),
                //       ),
                //     );
                //   },
                // ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
