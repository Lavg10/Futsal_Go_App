import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'dart:async';
// import'screens/team_registration_screen.dart';
// import 'screens/team_registration_screen.dart';
import 'team_registration_form.dart';
import 'fixtureview_screen.dart';

class FutsalGroundsScreen extends StatefulWidget {
  final int futsalId;
  final String futsalName;
  const FutsalGroundsScreen({
    required this.futsalId,
    required this.futsalName,
    Key? key,
  }) : super(key: key);

  @override
  State<FutsalGroundsScreen> createState() => _FutsalGroundsScreenState();
}

class _FutsalGroundsScreenState extends State<FutsalGroundsScreen> {
  Map<int, bool> _registrationStatus = {};
  List<dynamic> _grounds = [];
  bool _loading = true;
  List<dynamic> _tournaments = [];
  bool _tournamentsLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchGrounds();
    _fetchTournaments();
  }

  Future<void> _fetchGrounds() async {
    final grounds = await ApiService.fetchFutsalGrounds(
      widget.futsalId.toString(),
    );
    setState(() {
      _grounds = grounds;
      _loading = false;
    });
  }

  Future<void> _fetchTournaments() async {
    setState(() => _tournamentsLoading = true);
    try {
      final tournaments = await ApiService.fetchFutsalTournaments(
        widget.futsalId.toString(),
      );
      // Check registration status for each tournament
      Map<int, bool> regStatus = {};
      for (var t in tournaments) {
        final tid = t['id'] is int ? t['id'] : int.tryParse(t['id'].toString());
        if (tid != null) {
          regStatus[tid] = await ApiService.isUserRegisteredForTournament(tid);
        }
      }
      setState(() {
        _tournaments = tournaments;
        _tournamentsLoading = false;
        _registrationStatus = regStatus;
      });
    } catch (e) {
      setState(() {
        _tournaments = [];
        _tournamentsLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.futsalName)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _grounds.isEmpty
          ? const Center(child: Text('No grounds found.'))
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _grounds.length,
                    itemBuilder: (context, index) {
                      final ground = _grounds[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: ListTile(
                          title: Text(ground['ground_name'] ?? 'Ground'),
                          subtitle: Text(
                            '${ground['type']} | Rs. ${ground['price']}',
                          ),
                          leading:
                              ground['images'] != null &&
                                  ground['images'].isNotEmpty
                              ? Image.network(
                                  ground['images'][0],
                                  width: 60,
                                  height: 60,
                                  fit: BoxFit.cover,
                                )
                              : const Icon(Icons.image_not_supported),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    GroundBookingScreen(ground: ground),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  Divider(thickness: 1.5, color: Colors.green),
                  const Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 20.0,
                      vertical: 10,
                    ),
                    child: Text(
                      'Tournaments',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2396B3),
                      ),
                    ),
                  ),
                  if (_tournamentsLoading)
                    const Center(child: CircularProgressIndicator())
                  else if (_tournaments.isNotEmpty)
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _tournaments.length,
                      itemBuilder: (context, idx) {
                        final t = _tournaments[idx];
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16.0,
                            vertical: 8.0,
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.2),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ListTile(
                              leading: const Icon(
                                Icons.emoji_events,
                                color: Colors.orange,
                                size: 36,
                              ),
                              title: Text(
                                t['tournament_name'] ?? '-',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.sports_soccer,
                                        size: 16,
                                        color: Colors.teal,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Ground: ${t['ground_name'] ?? t['groundName'] ?? '-'}',
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.category,
                                        size: 16,
                                        color: Colors.blueGrey,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Ground Size: ${t['ground_type'] ?? _grounds.firstWhere((g) => g['id'] == t['ground_id'], orElse: () => null)?['type'] ?? '-'}',
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.calendar_today,
                                        size: 16,
                                        color: Colors.green,
                                      ),
                                      const SizedBox(width: 6),
                                      Text('Date: ${t['date'] ?? '-'}'),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.access_time,
                                        size: 16,
                                        color: Colors.deepPurple,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Time: ${(t['time_slots'] as List?)?.join(", ") ?? '-'}',
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.military_tech_rounded,
                                        size: 16,
                                        color: Colors.brown,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'First Price: ${t['team_limit'] ?? '-'}',
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.phone,
                                        size: 16,
                                        color: Colors.amber,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Phone Number: ${t['prize'] ?? '-'}',
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.attach_money,
                                            size: 16,
                                            color: Colors.red,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'Entry Fee: ${t['entry_fee'] ?? '-'}',
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 40),
                                      // Registration or closed message
                                      Center(
                                        child: Builder(
                                          builder: (context) {
                                            try {
                                              final tournamentDate =
                                                  DateTime.parse(t['date']);
                                              final deadline = tournamentDate
                                                  .subtract(
                                                    const Duration(hours: 12),
                                                  );
                                              if (DateTime.now().isBefore(
                                                deadline,
                                              )) {
                                                final tid = t['id'] is int
                                                    ? t['id']
                                                    : int.tryParse(
                                                        t['id'].toString(),
                                                      );
                                                if (tid != null &&
                                                    _registrationStatus[tid] ==
                                                        true) {
                                                  return const Text(
                                                    'Already Registered',
                                                    style: TextStyle(
                                                      color: Colors.green,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  );
                                                } else {
                                                  return ElevatedButton(
                                                    onPressed: () {
                                                      Navigator.push(
                                                        context,
                                                        MaterialPageRoute(
                                                          builder: (_) =>
                                                              TeamRegistrationForm(
                                                                tournamentId:
                                                                    t['id'],
                                                              ),
                                                        ),
                                                      );
                                                    },
                                                    child: const Text(
                                                      'Register',
                                                    ),
                                                  );
                                                }
                                              } else {
                                                return Text(
                                                  'Registration closed ',
                                                  style: TextStyle(
                                                    color: Colors.red,
                                                  ),
                                                );
                                              }
                                            } catch (e) {
                                              return const Text(
                                                'Invalid date',
                                                style: TextStyle(
                                                  color: Colors.red,
                                                ),
                                              );
                                            }
                                          },
                                        ),
                                      ),
                                      Center(
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.blueGrey,
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 8,
                                              horizontal: 14,
                                            ),
                                          ),
                                          icon: const Icon(Icons.group),
                                          label: const Text(
                                            'View Teams',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                          onPressed: () async {
                                            final tournamentId =
                                                t['tournament_id'] ?? t['id'];
                                            if (tournamentId != null) {
                                              final teams =
                                                  await ApiService.fetchTeamsForTournament(
                                                    tournamentId,
                                                  );
                                              showDialog(
                                                context: context,
                                                builder: (context) => AlertDialog(
                                                  title: const Text(
                                                    'Registered Teams',
                                                  ),
                                                  content: teams.isEmpty
                                                      ? const Text(
                                                          'No teams registered yet.',
                                                        )
                                                      : SizedBox(
                                                          width:
                                                              double.maxFinite,
                                                          child: SingleChildScrollView(
                                                            scrollDirection:
                                                                Axis.horizontal,
                                                            child: Column(
                                                              crossAxisAlignment:
                                                                  CrossAxisAlignment
                                                                      .start,
                                                              children: [
                                                                const Padding(
                                                                  padding:
                                                                      EdgeInsets.only(
                                                                        bottom:
                                                                            8.0,
                                                                      ),
                                                                  child: Row(
                                                                    children: [
                                                                      SizedBox(
                                                                        width:
                                                                            200,
                                                                        child: Text(
                                                                          'Team Name',
                                                                          style: TextStyle(
                                                                            fontWeight:
                                                                                FontWeight.bold,
                                                                            decoration:
                                                                                TextDecoration.underline,
                                                                          ),
                                                                        ),
                                                                      ),
                                                                      SizedBox(
                                                                        width:
                                                                            150,
                                                                        child: Text(
                                                                          'Captain',
                                                                          style: TextStyle(
                                                                            fontWeight:
                                                                                FontWeight.bold,
                                                                            decoration:
                                                                                TextDecoration.underline,
                                                                          ),
                                                                        ),
                                                                      ),
                                                                      SizedBox(
                                                                        width:
                                                                            120,
                                                                        child: Text(
                                                                          'Contact',
                                                                          style: TextStyle(
                                                                            fontWeight:
                                                                                FontWeight.bold,
                                                                            decoration:
                                                                                TextDecoration.underline,
                                                                          ),
                                                                        ),
                                                                      ),
                                                                      SizedBox(
                                                                        width:
                                                                            180,
                                                                        child: Text(
                                                                          'Location',
                                                                          style: TextStyle(
                                                                            fontWeight:
                                                                                FontWeight.bold,
                                                                            decoration:
                                                                                TextDecoration.underline,
                                                                          ),
                                                                        ),
                                                                      ),
                                                                    ],
                                                                  ),
                                                                ),
                                                                ...teams.map((
                                                                  team,
                                                                ) {
                                                                  return Padding(
                                                                    padding: const EdgeInsets.symmetric(
                                                                      vertical:
                                                                          4.0,
                                                                    ),
                                                                    child: Row(
                                                                      children: [
                                                                        SizedBox(
                                                                          width:
                                                                              200,
                                                                          child: Tooltip(
                                                                            message:
                                                                                team['team_name'] ??
                                                                                '-',
                                                                            child: Text(
                                                                              team['team_name'] ??
                                                                                  '-',
                                                                              overflow: TextOverflow.ellipsis,
                                                                            ),
                                                                          ),
                                                                        ),
                                                                        SizedBox(
                                                                          width:
                                                                              150,
                                                                          child: Tooltip(
                                                                            message:
                                                                                team['captain_name'] ??
                                                                                '-',
                                                                            child: Text(
                                                                              team['captain_name'] ??
                                                                                  '-',
                                                                              overflow: TextOverflow.ellipsis,
                                                                            ),
                                                                          ),
                                                                        ),
                                                                        SizedBox(
                                                                          width:
                                                                              120,
                                                                          child: Tooltip(
                                                                            message:
                                                                                team['contact'] ??
                                                                                '-',
                                                                            child: Text(
                                                                              team['contact'] ??
                                                                                  '-',
                                                                              overflow: TextOverflow.ellipsis,
                                                                            ),
                                                                          ),
                                                                        ),
                                                                        SizedBox(
                                                                          width:
                                                                              180,
                                                                          child: Tooltip(
                                                                            message:
                                                                                team['location'] ??
                                                                                '-',
                                                                            child: Text(
                                                                              team['location'] ??
                                                                                  '-',
                                                                              overflow: TextOverflow.ellipsis,
                                                                            ),
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  );
                                                                }).toList(),
                                                              ],
                                                            ),
                                                          ),
                                                        ),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.pop(
                                                            context,
                                                          ),
                                                      child: const Text(
                                                        'Close',
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              );
                                            } else {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'Tournament ID not found.',
                                                  ),
                                                ),
                                              );
                                            }
                                          },
                                        ),
                                      ),
                                      const SizedBox(height: 1),
                                      Center(
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                Colors.teal.shade700,
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 8,
                                              horizontal: 14,
                                            ),
                                          ),
                                          icon: const Icon(Icons.sports_soccer),
                                          label: const Text(
                                            'View Fixtures',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                          onPressed: () {
                                            final tournamentId =
                                                t['tournament_id'] ?? t['id'];
                                            if (tournamentId != null) {
                                              Navigator.of(context).push(
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      FixtureViewScreen(
                                                        tournamentId:
                                                            tournamentId,
                                                      ),
                                                ),
                                              );
                                            } else {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'Tournament ID not found.',
                                                  ),
                                                ),
                                              );
                                            }
                                          },
                                        ),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 9),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.0),
                      child: Text(
                        'No upcoming tournaments for this futsal.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }
}

class GroundBookingScreen extends StatefulWidget {
  final dynamic ground;
  const GroundBookingScreen({required this.ground, Key? key}) : super(key: key);

  @override
  State<GroundBookingScreen> createState() => _GroundBookingScreenState();
}

class _GroundBookingScreenState extends State<GroundBookingScreen> {
  DateTime _selectedDate = DateTime.now();
  List<String> _allSlots = [
    '06:00-07:00',
    '07:00-08:00',
    '08:00-09:00',
    '09:00-10:00',
    '10:00-11:00',
    '11:00-12:00',
    '12:00-13:00',
    '13:00-14:00',
    '14:00-15:00',
    '15:00-16:00',
    '16:00-17:00',
    '17:00-18:00',
    '18:00-19:00',
    '19:00-20:00',
    '20:00-21:00',
    '21:00-22:00',
  ];
  List<String> _bookedSlots = [];
  String? _selectedSlot;
  bool _loading = false;
  // Removed tournaments state

  @override
  void initState() {
    super.initState();
    _fetchBookedSlots();
  }

  Future<void> _fetchBookedSlots() async {
    setState(() => _loading = true);
    final bookings = await ApiService.fetchGroundBookings(
      widget.ground['id'].toString(),
      _selectedDate.toIso8601String().substring(0, 10),
    );
    final slots = <String>[];
    for (var b in bookings) {
      if (b['time_slot'] != null && b['time_slot'] is String) {
        slots.add(b['time_slot'] as String);
      }
      if (b['time_slots'] != null && b['time_slots'] is List) {
        for (var s in b['time_slots']) {
          if (s != null && s is String) slots.add(s);
        }
      }
    }
    setState(() {
      _bookedSlots = slots;
      _loading = false;
    });
  }

  Future<void> _bookSlot() async {
    if (_selectedSlot == null) return;
    // Extra safety: block booking if slot is already booked
    if (_bookedSlots.contains(_selectedSlot)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('This time slot is already booked!')),
      );
      return;
    }
    setState(() => _loading = true);
    final res = await ApiService.bookGround(
      groundId: widget.ground['id'].toString(),
      date: _selectedDate.toIso8601String().substring(0, 10),
      timeSlot: _selectedSlot!,
    );
    setState(() => _loading = false);
    if (res['success'] == true || res['message'] != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message'] ?? 'Booking successful!')),
      );
      _fetchBookedSlots();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['error'] ?? 'Booking failed!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.ground['ground_name'] ?? 'Ground')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('Select Date: '),
                      TextButton(
                        child: Text(
                          _selectedDate.toIso8601String().substring(0, 10),
                        ),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _selectedDate,
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 30),
                            ),
                          );
                          if (picked != null) {
                            setState(() => _selectedDate = picked);
                            _fetchBookedSlots();
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Available Time Slots:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _allSlots.map((slot) {
                      final booked = _bookedSlots.contains(slot);
                      return ChoiceChip(
                        label: Text(slot),
                        selected: _selectedSlot == slot,
                        onSelected: booked
                            ? null
                            : (selected) {
                                setState(() => _selectedSlot = slot);
                              },
                        selectedColor: Colors.green,
                        disabledColor: Colors.grey[300],
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: ElevatedButton(
                      onPressed: _selectedSlot == null || _loading
                          ? null
                          : _bookSlot,
                      child: const Text('Book Now'),
                    ),
                  ),

                  // Removed tournaments section
                ],
              ),
            ),
    );
  }
}
