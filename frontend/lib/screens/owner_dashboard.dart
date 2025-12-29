import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../controllers/owner_controller.dart';
import 'view_grounds.dart';
import 'fixtureview_screen.dart';
import '../services/auth_service.dart';

class _HomeCarousel extends StatefulWidget {
  final String futsalName;
  final List<dynamic> grounds;
  const _HomeCarousel({required this.futsalName, required this.grounds});

  @override
  State<_HomeCarousel> createState() => _HomeCarouselState();
}

class _HomeCarouselState extends State<_HomeCarousel> {
  int _currentIndex = 0;
  Timer? _timer;
  late final PageController _pageController;

  List<String> get _allImages {
    return widget.grounds
        .expand<String>(
          (g) => (g['images'] as List<dynamic>? ?? []).cast<String>(),
        )
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _startAutoScroll();
  }

  void _startAutoScroll() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (_allImages.isNotEmpty && _pageController.hasClients) {
        _currentIndex = (_currentIndex + 1) % _allImages.length;
        _pageController.animateToPage(
          _currentIndex,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final images = _allImages;
    final ownerController = Provider.of<OwnerController>(
      context,
      listen: false,
    );
    // Get today's date
    final today = DateTime.now();
    // Get accepted tournaments with date >= today
    final upcomingTournaments =
        ownerController.bookingsByStatus['accepted']?.where((b) {
          if (b['purpose'] != 'tournament') return false;
          if (b['date'] == null) return false;
          try {
            final d = DateTime.parse(b['date']);
            return !d.isBefore(DateTime(today.year, today.month, today.day));
          } catch (_) {
            return false;
          }
        }).toList() ??
        [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          // Show average rating
          Center(
            child: Consumer<OwnerController>(
              builder: (context, controller, _) {
                final avg = controller.averageRating;
                return Column(
                  children: [
                    Text(
                      'Average Rating',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal[800],
                      ),
                    ),
                    const SizedBox(height: 4),
                    avg != null
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.star, color: Colors.amber, size: 24),
                              const SizedBox(width: 4),
                              Text(
                                avg.toStringAsFixed(1),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          )
                        : const Text('No ratings yet'),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          const SizedBox(height: 10),
          Center(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              child: const Text(
                'Ground Images',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (images.isEmpty)
            const Center(child: Text('No ground images yet.'))
          else
            SizedBox(
              height: 180,
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() => _currentIndex = index);
                },
                itemCount: images.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 25.0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        images[index],
                        fit: BoxFit.cover,
                        width: double.infinity,
                      ),
                    ),
                  );
                },
              ),
            ),

          const SizedBox(height: 24),
          if (upcomingTournaments.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                'Tournaments',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ),
            const SizedBox(height: 10),
            ListView.separated(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: upcomingTournaments.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                final t = upcomingTournaments[idx];
                return Card(
                  color: Colors.grey[300],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8.0,
                      horizontal: 8.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ListTile(
                          leading: const Icon(
                            Icons.emoji_events,
                            color: Colors.orange,
                          ),
                          title: Text(
                            t['tournament_name'] ?? '-',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Futsal: ${ownerController.futsalName}'),
                              Text(
                                'Ground: ${t['ground_name'] ?? t['groundName'] ?? '-'}',
                              ),
                              Text('Date: ${t['date'] ?? '-'}'),
                              Text(
                                'Time: ${(t['time_slots'] as List?)?.join(", ") ?? '-'}',
                              ),
                              Text('First price: ${t['team_limit'] ?? '-'}'),
                              Text('Phone Number: ${t['prize'] ?? '-'}'),
                              Text('Entry Fee: ${t['entry_fee'] ?? '-'}'),
                            ],
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.teal.shade700,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(
                                vertical: 8,
                                horizontal: 14,
                              ),
                            ),
                            icon: const Icon(Icons.sports_soccer),
                            label: const Text(
                              'View Tournament Fixtures',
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
                                    builder: (_) => FixtureViewScreen(
                                      tournamentId: tournamentId,
                                    ),
                                  ),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Tournament ID not found.'),
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class OwnerDashboard extends StatefulWidget {
  @override
  State<OwnerDashboard> createState() => _OwnerDashboardState();
}

class _OwnerDashboardState extends State<OwnerDashboard> {
  final AuthService _authService = AuthService();
  int _currentIndex = 0;
  final _groundNameController = TextEditingController();
  final _typeController = TextEditingController();
  final _priceController = TextEditingController();
  List<File> _selectedImages = [];
  final ImagePicker _picker = ImagePicker();
  bool _isSubmitting = false;

  Future<void> _pickImages() async {
    final picked = await _picker.pickMultiImage();
    setState(() {
      _selectedImages = picked.map((x) => File(x.path)).toList();
    });
  }

  Future<void> _submitGround() async {
    final controller = Provider.of<OwnerController>(context, listen: false);
    if (_groundNameController.text.isEmpty ||
        _typeController.text.isEmpty ||
        _priceController.text.isEmpty)
      return;

    Map<String, dynamic> data = {
      'groundName': _groundNameController.text.trim(),
      'type': _typeController.text.trim(),
      'price': _priceController.text.trim(),
    };

    await controller.addGround(data, _selectedImages);
    _groundNameController.clear();
    _typeController.clear();
    _priceController.clear();
    _selectedImages.clear();

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Ground added successfully')));
  }

  List<Widget> _pages(OwnerController controller) => [
    _HomeCarousel(
      futsalName: controller.futsalName,
      grounds: controller.grounds,
    ),
    ViewGroundsPage(
      grounds: controller.grounds,
      onEdit: (index) => _showEditGroundDialog(context, controller, index),
    ),
    _buildAddGroundForm(),
    _buildBookingsTabBar(controller),
  ];

  void _showEditGroundDialog(
    BuildContext context,
    OwnerController controller,
    int index,
  ) {
    final ground = controller.grounds[index];
    final nameController = TextEditingController(
      text: ground['ground_name'] ?? ground['groundName'],
    );
    final typeController = TextEditingController(text: ground['type']);
    final priceController = TextEditingController(
      text: ground['price'].toString(),
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Ground'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Ground Name'),
            ),
            TextField(
              controller: typeController,
              decoration: const InputDecoration(labelText: 'Ground Type'),
            ),
            TextField(
              controller: priceController,
              decoration: const InputDecoration(labelText: 'Price'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await controller.editGround(index, {
                'ground_name': nameController.text,
                'type': typeController.text,
                'price': priceController.text,
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Ground updated successfully')),
              );
              setState(() {});
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  final _formKey =
      GlobalKey<FormState>(); // Put this at the top of your State class

  Widget _buildAddGroundForm() => SingleChildScrollView(
    padding: const EdgeInsets.all(16.0),
    child: Card(
      elevation: 8,
      shadowColor: Colors.green.withOpacity(0.3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add New Ground',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              // Ground Name
              TextFormField(
                controller: _groundNameController,
                decoration: InputDecoration(
                  labelText: 'Ground Name',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ground name is required';
                  }
                  // Check for duplicate ground (name+type)
                  final controller = Provider.of<OwnerController>(
                    context,
                    listen: false,
                  );
                  final exists = controller.grounds.any(
                    (g) =>
                        (g['ground_name'] ?? g['groundName'])
                                ?.toString()
                                .toLowerCase() ==
                            value.trim().toLowerCase() &&
                        (g['type']?.toString().toLowerCase() ==
                            _typeController.text.trim().toLowerCase()),
                  );
                  if (exists) return 'Ground already added';
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // Ground Type
              TextFormField(
                controller: _typeController,
                decoration: InputDecoration(
                  labelText: 'Ground Type (e.g. 7v7)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ground type is required';
                  }
                  if (!RegExp(r'^\d+v\d+$').hasMatch(value.trim())) {
                    return 'Type must be in format 7v7, 6v6, etc.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // Price
              TextFormField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Price per hour',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Price is required';
                  }
                  final price = int.tryParse(value);
                  if (price == null || price <= 0) {
                    return 'Enter a valid positive price';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Pick Image Button
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: _pickImages,
                icon: const Icon(Icons.photo_library),
                label: const Text('Pick Ground Images'),
              ),
              const SizedBox(height: 10),

              // Image Preview
              _selectedImages.isEmpty
                  ? const Text('No images selected')
                  : Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _selectedImages
                          .map(
                            (file) => ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.file(
                                file,
                                width: 90,
                                height: 90,
                                fit: BoxFit.cover,
                              ),
                            ),
                          )
                          .toList(),
                    ),
              const SizedBox(height: 20),

              // Submit Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: _isSubmitting
                      ? null
                      : () async {
                          if (_formKey.currentState!.validate()) {
                            if (_selectedImages.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Please select at least one image.',
                                  ),
                                ),
                              );
                              return;
                            }
                            setState(() => _isSubmitting = true);
                            try {
                              await _submitGround();
                            } finally {
                              setState(() => _isSubmitting = false);
                            }
                          }
                        },
                  child: _isSubmitting
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            ),
                            SizedBox(width: 12),
                            Text('Adding...'),
                          ],
                        )
                      : const Text('Submit'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildBookingsTabBar(OwnerController controller) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          const TabBar(
            labelColor: Colors.green,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.green,
            tabs: [
              Tab(text: 'Pending'),
              Tab(text: 'Accepted'),
              Tab(text: 'Rejected'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: ['pending', 'accepted', 'rejected'].map((status) {
                final bookings = controller.bookingsByStatus[status] ?? [];
                return bookings.isEmpty
                    ? const Center(child: Text('No bookings found.'))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemCount: bookings.length,
                        itemBuilder: (context, index) {
                          final b = bookings[index];
                          final isTournament = (b['purpose'] == 'tournament');
                          final groundType =
                              b['type'] != null &&
                                  b['type'].toString().isNotEmpty
                              ? ' (${b['type']})'
                              : '';
                          return Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 3,
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Ground: ${b['ground_name'] ?? b['groundName'] ?? 'Unnamed Ground'}$groundType',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  if (b['user_name'] != null &&
                                      b['user_name'].toString().isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'User: ${b['user_name']}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ],
                                  if (isTournament) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      '🏆 Tournament: ${b['tournament_name'] ?? '-'}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black,
                                      ),
                                    ),
                                    Text(
                                      'First Price: ${b['team_limit'] ?? '-'}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black,
                                      ),
                                    ),
                                    Text(
                                      'Phone: ${b['prize'] ?? '-'}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black,
                                      ),
                                    ),
                                    Text(
                                      'Entry Fee: ${b['entry_fee'] ?? '-'}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 6),
                                  Text(
                                    '📅 ${b['date']}    🕒 ${b['time_slot'] ?? (b['time_slots'] != null && b['time_slots'] is List && b['time_slots'].isNotEmpty ? (b['time_slots'] as List).join(", ") : '-')}',
                                  ),
                                  if (status == 'pending') ...[
                                    const SizedBox(height: 10),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        ElevatedButton(
                                          onPressed: () =>
                                              controller.updateBookingStatus(
                                                b['id'].toString(),
                                                'accepted',
                                              ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.green,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                          child: const Text('Accept'),
                                        ),
                                        const SizedBox(width: 10),
                                        ElevatedButton(
                                          onPressed: () =>
                                              controller.updateBookingStatus(
                                                b['id'].toString(),
                                                'rejected',
                                              ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.red,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                          child: const Text('Reject'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Logout"),
        content: const Text("Do you really want to logout?"),
        actions: [
          TextButton(
            child: const Text("No"),
            onPressed: () => Navigator.of(context).pop(),
          ),
          TextButton(
            child: const Text("Yes"),
            onPressed: () async {
              // try {
              //   await _authService.logout();
              try {
                final controller = Provider.of<OwnerController>(
                  context,
                  listen: false,
                );
                await controller.logout();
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
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final controller = Provider.of<OwnerController>(context, listen: false);
      controller.loadOwnerData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<OwnerController>(
      builder: (context, controller, _) {
        return Scaffold(
          appBar: AppBar(
            // title: const Text('Owner Dashboard'),
            title: Text(
              controller.futsalName.isNotEmpty
                  ? controller.futsalName
                  : (controller.ownerName?.isNotEmpty == true
                        ? controller.ownerName!
                        : 'Owner'),
            ),

            backgroundColor: Colors.teal.shade400,
            actions: [
              IconButton(
                icon: const Icon(Icons.logout),
                onPressed: _showLogoutDialog,
                tooltip: 'Logout',
              ),
            ],
          ),
          body: _pages(controller)[_currentIndex],
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) => setState(() => _currentIndex = index),
            selectedItemColor: Colors.green,
            unselectedItemColor: Colors.grey,
            type: BottomNavigationBarType.fixed,
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
              BottomNavigationBarItem(
                icon: Icon(Icons.view_list),
                label: 'View Grounds',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.add),
                label: 'Add Ground',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.calendar_today),
                label: 'Bookings',
              ),
            ],
          ),
        );
      },
    );
  }
}
