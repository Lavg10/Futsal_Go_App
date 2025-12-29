import 'package:flutter/material.dart';
import '../services/api_service.dart';

class OwnerBookingsScreen extends StatefulWidget {
  final String futsalId;
  const OwnerBookingsScreen({required this.futsalId, Key? key})
    : super(key: key);

  @override
  State<OwnerBookingsScreen> createState() => _OwnerBookingsScreenState();
}

class _OwnerBookingsScreenState extends State<OwnerBookingsScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> _bookings = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchBookings();
  }

  Future<void> _fetchBookings() async {
    setState(() => _loading = true);
    try {
      final bookings = await _apiService.fetchOwnerBookings(widget.futsalId);
      setState(() {
        _bookings = bookings;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load bookings')));
    }
  }

  Future<void> _updateStatus(String bookingId, String status) async {
    final success = await _apiService.updateOwnerBookingStatus(
      bookingId,
      status,
    );
    if (success) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Booking $status')));
      _fetchBookings();
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to update status')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Owner Bookings')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _bookings.isEmpty
          ? const Center(child: Text('No bookings found.'))
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildBookingSection(
                    'Pending',
                    _bookings.where((b) => b['status'] == 'pending').toList(),
                  ),
                  _buildBookingSection(
                    'Accepted',
                    _bookings.where((b) => b['status'] == 'accepted').toList(),
                  ),
                  _buildBookingSection(
                    'Rejected',
                    _bookings.where((b) => b['status'] == 'rejected').toList(),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildBookingSection(String title, List<dynamic> bookings) {
    if (bookings.isEmpty) return SizedBox();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          ...bookings.map(
            (b) => Card(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ListTile(
                title: Text('Ground: ${b['ground_name']}'),
                subtitle: Text(
                  'Date: ${b['date']}\nTime: ${b['time_slot']}\nStatus: ${b['status']}',
                ),
                trailing: b['status'] == 'pending'
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.check, color: Colors.green),
                            onPressed: () =>
                                _updateStatus(b['id'].toString(), 'accepted'),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.red),
                            onPressed: () =>
                                _updateStatus(b['id'].toString(), 'rejected'),
                          ),
                        ],
                      )
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
