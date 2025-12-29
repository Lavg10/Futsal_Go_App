import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'fixtureview_screen.dart';

class AdminDashboard extends StatefulWidget {
  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  Widget _buildTournamentsTab() {
    // Filter bookings for tournaments only
    final tournaments = _bookings
        .where((b) => b['purpose'] == 'tournament')
        .toList();
    if (tournaments.isEmpty) {
      return const Center(child: Text('No tournaments found'));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(10),
      itemCount: tournaments.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final t = tournaments[i];
        return Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 3,
          child: ListTile(
            title: Text(
              t['tournament_name'] ?? '-',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ground: ${t['ground'] != null ? t['ground']['ground_name'] ?? '-' : '-'}',
                  ),
                  Text('Date: ${t['date'] ?? '-'}'),
                  Text('Status: ${t['status'] ?? '-'}'),
                  if (t['prize'] != null) Text('First Prize: ${t['prize']}'),
                  if (t['team_count'] != null)
                    Text('Teams: ${t['team_count']}'),
                  if (t['organizer'] != null && t['organizer']['name'] != null)
                    Text('Organizer: ${t['organizer']['name']}'),
                ],
              ),
            ),
            onTap: () {
              if (t['id'] != null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => FixtureViewScreen(tournamentId: t['id']),
                  ),
                );
              }
            },
          ),
        );
      },
    );
  }

  int _selectedIndex = 0;
  int _userCount = 0;
  int _ownerCount = 0;
  int _organizerCount = 0;
  List<dynamic> _users = [];
  List<dynamic> _bookings = [];
  // Placeholder for tournaments list
  List<dynamic> _tournaments = [];
  bool _loading = true;
  final AuthService authService = AuthService();

  @override
  void initState() {
    super.initState();
    _fetchCountsAndUsers();
    _fetchBookings();
  }

  Future<void> _fetchCountsAndUsers() async {
    setState(() => _loading = true);
    try {
      final users = await ApiService.getAllUsers();
      setState(() {
        _users = users;
        _userCount = users.where((u) => u['role'] == 'user').length;
        _ownerCount = users.where((u) => u['role'] == 'owner').length;
        _organizerCount = users.where((u) => u['role'] == 'organizer').length;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load users')));
    }
  }

  Future<void> _fetchBookings() async {
    try {
      final bookings = await ApiService.getAllBookings();
      setState(() {
        _bookings = bookings;
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load bookings')));
    }
  }

  Future<void> _deleteUser(int userId) async {
    final success = await ApiService.deleteUser(userId);
    if (success) {
      setState(() {
        _users.removeWhere((u) => u['id'] == userId);
        _userCount = _users.where((u) => u['role'] == 'user').length;
        _ownerCount = _users.where((u) => u['role'] == 'owner').length;
        _organizerCount = _users.where((u) => u['role'] == 'organizer').length;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('User deleted')));
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to delete user')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: const Color.fromARGB(255, 81, 126, 120),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () => _showLogoutConfirmation(context),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _selectedIndex == 0
          ? _buildHomeTab()
          : _selectedIndex == 1
          ? _buildUsersTab()
          : _selectedIndex == 2
          ? _buildBookingsTab()
          : _buildTournamentsTab(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (i) => setState(() => _selectedIndex = i),
        selectedItemColor: Colors.blue,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Users'),
          BottomNavigationBarItem(
            icon: Icon(Icons.book_online),
            label: 'Bookings',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.emoji_events),
            label: 'Tournaments',
          ),
        ],
      ),
    );
  }

  Widget _buildHomeTab() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildStatCard('Total Users', _userCount, Colors.blue),
          const SizedBox(height: 15),
          _buildStatCard('Total Owners', _ownerCount, Colors.green),
          const SizedBox(height: 15),
          _buildStatCard('Total Organizers', _organizerCount, Colors.orange),
        ],
      ),
    );
  }

  Future<void> _showLogoutConfirmation(BuildContext context) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text('Do you really want to logout?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('No'),
            ),
            TextButton(
              onPressed: () async {
                try {
                  await authService.logout();
                  if (mounted) {
                    Navigator.of(context).pop();
                    Navigator.of(context).pushReplacementNamed('/login');
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Logged out successfully')),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Logout failed')),
                    );
                  }
                }
              },
              child: const Text('Yes'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(String title, int count, Color color) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 4,
      color: color.withOpacity(0.1),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color,
          child: Text(
            count.toString(),
            style: const TextStyle(color: Colors.white),
          ),
        ),
        title: Text(title, style: const TextStyle(fontSize: 18)),
      ),
    );
  }

  Widget _buildUsersTab() {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: ListView.separated(
        itemCount: _users.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final user = _users[i];
          return Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 3,
            child: ListTile(
              title: Text(
                user['name'] ?? '-',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Email: ${user['email'] ?? '-'}'),
                    Text('Role: ${user['role'] ?? '-'}'),
                    Text('Phone: ${user['phone'] ?? '-'}'),
                    if (user['role'] == 'owner')
                      Text('Futsal Rating: ${user['avg_ratings'] ?? '-'}'),
                  ],
                ),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Delete User'),
                      content: const Text(
                        'Are you sure you want to delete this user?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    await _deleteUser(user['id']);
                  }
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBookingsTab() {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: _bookings.isEmpty
          ? const Center(child: Text('No bookings found'))
          : ListView.separated(
              itemCount: _bookings.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final booking = _bookings[i];
                return Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 3,
                  child: ListTile(
                    title: Text(
                      booking['user']['name'] ?? '-',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ground: ${booking['ground']['ground_name'] ?? '-'}',
                          ),
                          if (booking['purpose'] == 'tournament') ...[
                            Text(
                              'Tournament: ${booking['tournament_name'] ?? '-'}',
                            ),

                            if (booking['prize'] != null)
                              Text('First Prize: ${booking['prize']}'),
                            // Add more fields as needed
                          ],
                          Text('Date: ${booking['date'] ?? '-'}'),
                          Text('Status: ${booking['status'] ?? '-'}'),
                          if (booking['time_slot'] != null)
                            Text('Time Slot: ${booking['time_slot']}'),
                          if (booking['time_slots'] != null)
                            Text('Time Slots: ${booking['time_slots']}'),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
