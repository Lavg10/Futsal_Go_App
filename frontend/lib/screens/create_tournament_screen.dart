import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import '../services/api_service.dart';

class CreateTournamentScreen extends StatefulWidget {
  const CreateTournamentScreen({Key? key}) : super(key: key);

  @override
  State<CreateTournamentScreen> createState() => _CreateTournamentScreenState();
}

class _CreateTournamentScreenState extends State<CreateTournamentScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedFutsalId;
  String? _selectedGroundId;
  int? _teamLimit;
  String? _tournamentName;
  // Removed unused fields
  String? _entryFeeText;
  String? _prizeText;
  DateTime? _selectedDate;
  List<String> _selectedTimeSlots = [];

  List<dynamic> _nearbyFutsals = [];
  List<dynamic> _grounds = [];
  bool _loadingFutsals = true;
  bool _loadingGrounds = false;
  // Removed unused field
  List<String> _bookedSlots = [];

  // Use the same slot format as user booking screen: '08:00-09:00', '09:00-10:00', ...
  final List<String> _timeSlots = [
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

  @override
  void initState() {
    super.initState();
    _getLocationAndNearbyFutsals();
  }

  Future<void> _getLocationAndNearbyFutsals() async {
    setState(() {
      _loadingFutsals = true;
    });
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
          _loadingFutsals = false;
        });
        return;
      }
      final position = await Geolocator.getCurrentPosition();
      // Removed assignment to _userPosition
      final futsals = await ApiService.fetchAllFutsals();
      // Filter futsals within 5km
      List<dynamic> nearby = futsals.where((f) {
        final lat = f['lat'], lng = f['lng'];
        if (lat == null || lng == null) return false;
        final dist = ApiService.haversine(
          position.latitude,
          position.longitude,
          lat is int ? lat.toDouble() : lat,
          lng is int ? lng.toDouble() : lng,
        );
        return dist <= 5.0;
      }).toList();
      setState(() {
        _nearbyFutsals = nearby;
        _loadingFutsals = false;
      });
    } catch (e) {
      setState(() {
        _loadingFutsals = false;
      });
    }
  }

  Future<void> _fetchGroundsForFutsal(String futsalId) async {
    setState(() {
      _loadingGrounds = true;
      _grounds = [];
      _selectedGroundId = null;
    });
    try {
      final grounds = await ApiService.fetchFutsalGrounds(futsalId);
      setState(() {
        _grounds = grounds;
        _loadingGrounds = false;
      });
    } catch (e) {
      setState(() {
        _loadingGrounds = false;
      });
    }
  }

  Future<void> _fetchBookedSlots() async {
    if (_selectedGroundId == null || _selectedDate == null) {
      setState(() {
        _bookedSlots = [];
      });
      return;
    }
    try {
      final bookings = await ApiService.fetchGroundBookings(
        _selectedGroundId!,
        DateFormat('yyyy-MM-dd').format(_selectedDate!),
      );
      final slots = <String>[];
      for (var b in bookings) {
        if (b['status'] == 'accepted' || b['status'] == 'pending') {
          // Add all slots from time_slots (tournament)
          if (b['time_slots'] != null && b['time_slots'] is List) {
            for (var slot in b['time_slots']) {
              if (slot != null && slot is String) slots.add(slot);
            }
          }
          // Add single slot from time_slot (user)
          if (b['time_slot'] != null && b['time_slot'] is String) {
            slots.add(b['time_slot'] as String);
          }
        }
      }
      setState(() {
        _bookedSlots = slots;
      });
    } catch (e) {
      setState(() {
        _bookedSlots = [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Create Tournament')),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: _loadingFutsals
            ? Center(child: CircularProgressIndicator())
            : Form(
                key: _formKey,
                child: ListView(
                  children: [
                    DropdownButtonFormField<String>(
                      decoration: InputDecoration(labelText: 'Select Futsal'),
                      value: _selectedFutsalId,
                      items: _nearbyFutsals
                          .map(
                            (f) => DropdownMenuItem(
                              value: f['id'].toString(),
                              child: Text(f['futsal_name'] ?? ''),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        setState(() {
                          _selectedFutsalId = val;
                        });
                        if (val != null) _fetchGroundsForFutsal(val);
                      },
                      validator: (val) =>
                          val == null ? 'Please select a futsal' : null,
                    ),
                    SizedBox(height: 18),
                    _loadingGrounds
                        ? Center(child: CircularProgressIndicator())
                        : DropdownButtonFormField<String>(
                            decoration: InputDecoration(
                              labelText: 'Select Ground',
                            ),
                            value: _selectedGroundId,
                            items: _grounds
                                .map<DropdownMenuItem<String>>(
                                  (g) => DropdownMenuItem<String>(
                                    value: g['id'].toString(),
                                    child: Text(
                                      '${g['ground_name'] ?? ''}${(g['type'] != null && g['type'].toString().isNotEmpty ? ' (' + g['type'].toString() + ')' : (g['ground_type'] != null && g['ground_type'].toString().isNotEmpty ? ' (' + g['ground_type'].toString() + ')' : ''))}',
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) async {
                              setState(() => _selectedGroundId = val);
                              await _fetchBookedSlots();
                            },
                            validator: (val) =>
                                val == null ? 'Please select a ground' : null,
                          ),
                    SizedBox(height: 18),
                    TextFormField(
                      decoration: InputDecoration(labelText: 'Tournament Name'),
                      validator: (val) => val == null || val.isEmpty
                          ? 'Enter tournament name'
                          : null,
                      onChanged: (val) => _tournamentName = val,
                    ),
                    SizedBox(height: 18),
                    TextFormField(
                      decoration: InputDecoration(labelText: 'first Price'),
                      keyboardType: TextInputType.number,
                      validator: (val) => val == null || val.isEmpty
                          ? 'Enter first price'
                          : null,
                      onChanged: (val) => _teamLimit = int.tryParse(val),
                    ),
                    SizedBox(height: 18),
                    TextFormField(
                      decoration: InputDecoration(labelText: ' Phone Number'),
                      keyboardType: TextInputType.text,
                      validator: (val) => val == null || val.isEmpty
                          ? 'Enter phone number'
                          : null,
                      onChanged: (val) => _prizeText = val,
                    ),
                    SizedBox(height: 18),
                    TextFormField(
                      decoration: InputDecoration(labelText: 'Entry Fee (NPR)'),
                      keyboardType: TextInputType.number,
                      validator: (val) =>
                          val == null || val.isEmpty ? 'Enter entry fee' : null,
                      onChanged: (val) => _entryFeeText = val,
                    ),
                    SizedBox(height: 18),
                    SizedBox(height: 18),
                    ListTile(
                      title: Text(
                        _selectedDate == null
                            ? 'Select Date'
                            : DateFormat('yyyy-MM-dd').format(_selectedDate!),
                      ),
                      trailing: Icon(Icons.calendar_today),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(Duration(days: 365)),
                        );
                        if (picked != null) {
                          setState(() => _selectedDate = picked);
                          await _fetchBookedSlots();
                        }
                      },
                    ),
                    const Text(
                      'Select Time Slots:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _timeSlots.map((slot) {
                        final selected = _selectedTimeSlots.contains(slot);
                        final isBooked = _bookedSlots.contains(slot);
                        return ChoiceChip(
                          label: Text(
                            slot,
                            style: TextStyle(
                              color: isBooked ? Colors.grey[500] : null,
                            ),
                          ),
                          selected: selected,
                          onSelected: isBooked
                              ? null
                              : (val) {
                                  setState(() {
                                    if (val) {
                                      _selectedTimeSlots.add(slot);
                                    } else {
                                      _selectedTimeSlots.remove(slot);
                                    }
                                  });
                                },
                          selectedColor: Colors.green,
                          backgroundColor: isBooked
                              ? Colors.grey[200]
                              : Colors.grey[100],
                          disabledColor: Colors.grey[200],
                        );
                      }).toList(),
                    ),
                    if (_selectedTimeSlots.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(
                          'Please select at least one time slot',
                          style: TextStyle(color: Colors.red, fontSize: 12),
                        ),
                      ),
                    SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () async {
                        if (_formKey.currentState!.validate() &&
                            _selectedTimeSlots.isNotEmpty) {
                          if (_selectedFutsalId == null ||
                              _selectedGroundId == null ||
                              _selectedDate == null)
                            return;
                          // Removed unused variable
                          final bookingData = {
                            'ground_id': _selectedGroundId,
                            'date': DateFormat(
                              'yyyy-MM-dd',
                            ).format(_selectedDate!),
                            'time_slots': _selectedTimeSlots,
                            'tournament_name': _tournamentName,
                            'team_limit': _teamLimit,
                            'prize': _prizeText,
                            'entry_fee': _entryFeeText,
                          };
                          print('DEBUG bookingData: ' + bookingData.toString());
                          final result = await ApiService.addTournamentBooking(
                            bookingData,
                          );
                          if (result['success'] == true) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Tournament created and booking sent!',
                                ),
                              ),
                            );
                            Navigator.pop(context);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  result['error'] ??
                                      'Failed to create tournament booking.',
                                ),
                              ),
                            );
                          }
                        }
                      },
                      child: Text('Create Tournament'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
