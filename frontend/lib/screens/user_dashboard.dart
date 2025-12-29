import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'futsal_grounds_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserDashboard extends StatefulWidget {
  const UserDashboard({Key? key}) : super(key: key);
  @override
  State<UserDashboard> createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard> {
  List<dynamic> _bookingHistory = [];
  bool _historyLoading = false;
  Position? _userPosition;
  List<dynamic> _futsals = [];
  List<dynamic> _filteredFutsals = [];
  List<dynamic> _recommendedFutsals = [];
  final _searchController = TextEditingController();
  bool _loading = true;
  final AuthService authService = AuthService();

  String? _userName;

  @override
  void initState() {
    super.initState();
    _getLocationAndFutsals();
    _loadUserName(); // Restore the call to _loadUserName
  }

  Future<void> _loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userName = prefs.getString('name') ?? '';
    });
  }

  Future<void> _showBookingHistoryDialog() async {
    setState(() => _historyLoading = true);
    try {
      final history = await ApiService.fetchUserBookingHistory();
      setState(() {
        _bookingHistory = history;
        _historyLoading = false;
      });
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: Colors.white,
          title: const Text(
            'Your Booking History',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 20,
              color: Colors.teal,
            ),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: _bookingHistory.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text(
                      'No bookings yet.',
                      style: TextStyle(fontSize: 16, color: Colors.black54),
                    ),
                  )
                : SizedBox(
                    width: 350,
                    height: 400,
                    child: ListView.builder(
                      itemCount: _bookingHistory.length,
                      itemBuilder: (context, i) {
                        final b = _bookingHistory[i];
                        final status = (b['status'] ?? '')
                            .toString()
                            .toLowerCase();
                        Color statusColor = Colors.grey;
                        if (status == 'pending') statusColor = Colors.orange;
                        if (status == 'approved') statusColor = Colors.green;
                        if (status == 'rejected') statusColor = Colors.red;

                        return Container(
                          margin: const EdgeInsets.symmetric(vertical: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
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
                              // Text(
                              //   'Futsal: ${b['futsal_name'] ?? 'Futsal'}',
                              //   style: const TextStyle(
                              //     fontSize: 16,
                              //     fontWeight: FontWeight.bold,
                              //   ),
                              // ),
                              Text(
                                'Ground: ${b['ground_name'] ?? 'Ground'}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.calendar_today,
                                    size: 16,
                                    color: Colors.black54,
                                  ),
                                  const SizedBox(width: 6),
                                  Text("Date: ${b['date']}"),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.access_time,
                                    size: 16,
                                    color: Colors.black54,
                                  ),
                                  const SizedBox(width: 6),
                                  Text("Time: ${b['time_slot'] ?? '-'}"),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.verified,
                                    size: 16,
                                    color: Colors.black54,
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
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      b['status'].toString().toUpperCase(),
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: statusColor,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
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
      setState(() => _historyLoading = false);
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Error'),
          content: Text('Failed to load booking history.'),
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

  Future<void> _getLocationAndFutsals() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) await Geolocator.openLocationSettings();
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied)
        return;

      final position = await Geolocator.getCurrentPosition();
      setState(() => _userPosition = position);

      final futsals = await ApiService.fetchAllFutsals();
      _processFutsals(futsals);

      // Fetch recommended futsals from backend
      final recommended = await ApiService.fetchRecommendedFutsals();
      // Log the API response for debugging
      print('[DEBUG] Recommended futsals API response:');
      for (var f in recommended) {
        print(
          'Futsal: \\${f['futsal_name']} | avg_rating: \\${f['avg_rating']} | id: \\${f['id']}',
        );
      }
      setState(() {
        _recommendedFutsals = recommended;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  void _processFutsals(List<dynamic> futsals) {
    if (_userPosition == null) {
      setState(() {
        _futsals = futsals;
        _filteredFutsals = futsals;
        _recommendedFutsals = [];
        _loading = false;
      });
      return;
    }
    for (var f in futsals) {
      final lat = f['lat'], lng = f['lng'];
      if (lat != null && lng != null) {
        f['distance'] = ApiService.haversine(
          _userPosition!.latitude,
          _userPosition!.longitude,
          lat is int ? lat.toDouble() : lat,
          lng is int ? lng.toDouble() : lng,
        );
      } else {
        f['distance'] = null;
      }
    }
    futsals.sort(
      (a, b) => (a['distance'] ?? 9999).compareTo(b['distance'] ?? 9999),
    );
    setState(() {
      _futsals = futsals;
      _filteredFutsals = futsals;
      _recommendedFutsals = futsals
          .where((f) => f['distance'] != null && f['distance'] <= 4)
          .toList();
      _loading = false;
    });
  }

  void _onSearchChanged() {
    final keyword = _searchController.text.toLowerCase();
    setState(() {
      _filteredFutsals = keyword.isEmpty
          ? _futsals
          : _futsals.where((f) {
              final name = (f['futsal_name'] ?? '').toString().toLowerCase();
              final location = (f['location'] ?? '').toString().toLowerCase();
              return name.contains(keyword) || location.contains(keyword);
            }).toList();
    });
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

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF6F9FC),
      appBar: AppBar(
        backgroundColor: Colors.teal.shade400,
        elevation: 4,
        title: Text(
          _userName != null && _userName!.isNotEmpty ? _userName! : 'User',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () {
              setState(() => _loading = true);
              _getLocationAndFutsals();
            },
          ),
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Booking History',
            onPressed: _historyLoading ? null : _showBookingHistoryDialog,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () => _showLogoutConfirmation(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(color: Colors.grey.shade200, blurRadius: 10),
                ],
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => _onSearchChanged(),
                decoration: InputDecoration(
                  hintText: 'Search futsal by name or location',
                  prefixIcon: const Icon(Icons.search, color: Colors.teal),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 18,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (_searchController.text.isEmpty && _futsals.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Nearby You",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _futsals.length,
                    itemBuilder: (context, index) =>
                        _FutsalCard(futsal: _futsals[index]),
                  ),
                  const SizedBox(height: 30),
                  if (_recommendedFutsals.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Recommended Futsals",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.teal,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _recommendedFutsals.length,
                          itemBuilder: (context, index) =>
                              // _FutsalCard(futsal: _recommendedFutsals[index]),
                              _FutsalCard(
                                key: ValueKey(_recommendedFutsals[index]['id']),
                                futsal: _recommendedFutsals[index],
                              ),
                        ),
                      ],
                    ),
                ],
              ),
            if (_searchController.text.isNotEmpty)
              (_filteredFutsals.isEmpty)
                  ? const Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Center(
                        child: Text(
                          "No futsals found",
                          style: TextStyle(color: Colors.black54),
                        ),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _filteredFutsals.length,
                      itemBuilder: (context, index) =>
                          _FutsalCard(futsal: _filteredFutsals[index]),
                    ),
          ],
        ),
      ),
    );
  }
}

class _FutsalCard extends StatefulWidget {
  final dynamic futsal;
  const _FutsalCard({Key? key, required this.futsal}) : super(key: key);

  @override
  State<_FutsalCard> createState() => _FutsalCardState();
}

class _FutsalCardState extends State<_FutsalCard> {
  double? _averageRating;
  int? _userRating;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    // Use avg_rating from futsal object if available (for recommendations)
    if (widget.futsal['avg_rating'] != null) {
      _averageRating = (widget.futsal['avg_rating'] is int)
          ? (widget.futsal['avg_rating'] as int).toDouble()
          : (widget.futsal['avg_rating'] as double?);
      _loading = false;
      // Still fetch user rating if needed
      _fetchUserRating();
    } else {
      _fetchRatings();
    }
  }

  Future<void> _fetchUserRating() async {
    try {
      final userRes = await ApiService.getFutsalUserRating(widget.futsal['id']);
      if (!mounted) return;
      setState(() {
        _userRating = userRes;
      });
    } catch (e) {}
  }

  Future<void> _fetchRatings() async {
    try {
      final avgRes = await ApiService.getFutsalAverageRating(
        widget.futsal['id'],
      );
      final userRes = await ApiService.getFutsalUserRating(widget.futsal['id']);
      if (!mounted) return;
      setState(() {
        _averageRating = avgRes;
        _userRating = userRes;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _rateFutsal(double rating) async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      print('[DEBUG] Futsal object: \\${widget.futsal}');
      print("[DEBUG] Sending owner ID: '\\${widget.futsal['id']}'");
      final avg = await ApiService.rateFutsal(
        widget.futsal['id'],
        rating.toInt(),
      );
      if (!mounted) return;
      setState(() {
        _userRating = rating.toInt();
        _averageRating = avg;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      // Print error details for debugging
      print('[RATING ERROR] $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to submit rating: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final futsal = widget.futsal;
    final String? coverPhoto = futsal['coverPhoto'];
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => FutsalGroundsScreen(
              futsalId: int.parse(futsal['id'].toString()),
              futsalName: futsal['futsal_name'] ?? '',
            ),
          ),
        );
      },
      child: Container(
        width: 250,
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              child: coverPhoto != null
                  ? Image.network(
                      coverPhoto,
                      height: 130,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      height: 130,
                      color: Colors.grey[300],
                      child: const Center(
                        child: Icon(Icons.image, size: 60, color: Colors.white),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    futsal['futsal_name'] ?? '',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    futsal['location'] ?? '',
                    style: const TextStyle(color: Colors.black54),
                  ),
                  if (futsal['distance'] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6.0),
                      child: Text(
                        "📍 ${futsal['distance'].toStringAsFixed(2)} km away",
                        style: TextStyle(color: Colors.teal.shade700),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    'Contact: ${futsal['phone'] ?? 'No contact number'}',
                    style: const TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 8),
                  if (_loading)
                    const Center(child: CircularProgressIndicator())
                  else ...[
                    Row(
                      children: [
                        const Text('Avg: '),
                        RatingBarIndicator(
                          rating: _averageRating ?? 0,
                          itemCount: 5,
                          itemSize: 18,
                          itemBuilder: (context, _) =>
                              Icon(Icons.star, color: Colors.amber),
                        ),
                        Text(' (${(_averageRating ?? 0).toStringAsFixed(1)})'),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('Your rating:'),
                    RatingBar.builder(
                      initialRating: (_userRating ?? 0).toDouble(),
                      minRating: 1,
                      direction: Axis.horizontal,
                      allowHalfRating: false,
                      itemCount: 5,
                      itemSize: 24,
                      itemBuilder: (context, _) =>
                          Icon(Icons.star, color: Colors.blue),
                      onRatingUpdate: _rateFutsal,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
