import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:geolocator/geolocator.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
// import '../../../constants/api_constants.dart';
import 'package:http/http.dart' as http;

class SignUpScreen extends StatefulWidget {
  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _extraCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  bool _showPassword = false;

  double? _latitude;
  double? _longitude;
  String _formType = 'user';
  bool _loading = false;
  String? _error;

  final AuthService _auth = AuthService();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _phoneCtrl.dispose();
    _extraCtrl.dispose();
    _locationCtrl.dispose();
    _ageCtrl.dispose();
    super.dispose();
  }

  Future<void> _getLocation() async {
    try {
      LocationPermission permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() => _error = "Location permission denied");
        return;
      }

      Position pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final reverseGeocodeUrl =
          'https://nominatim.openstreetmap.org/reverse?format=json&lat=${pos.latitude}&lon=${pos.longitude}';
      final response = await http.get(
        Uri.parse(reverseGeocodeUrl),
        headers: {'User-Agent': 'Flutter Futsal App'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final locationName = data['display_name'] ?? 'Current Location';
        setState(() {
          _latitude = pos.latitude;
          _longitude = pos.longitude;
          _locationCtrl.text = locationName;
          _error = null;
        });
      } else {
        setState(() => _error = "Failed to get location name");
      }
    } catch (e) {
      setState(() => _error = "Failed to get location: $e");
    }
  }

  Future<List<Map<String, dynamic>>> _getLocationSuggestions(
    String query,
  ) async {
    if (query.isEmpty) return [];

    final url =
        'https://nominatim.openstreetmap.org/search?q=$query&format=json&addressdetails=1&limit=5';
    try {
      final response = await http.get(
        Uri.parse(url),
        headers: {'User-Agent': 'Flutter Futsal App'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      setState(() => _error = "Failed to fetch locations: $e");
      return [];
    }
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _auth.register(
        name: _nameCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text.trim(),
        role: _formType,
        extra: _extraCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        age: _ageCtrl.text.trim(),
        location: _locationCtrl.text.trim(),
        lat: _latitude,
        lng: _longitude,
      );

      setState(() => _loading = false);

      // Show dialog to tell user to verify email
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text('Verify your email'),
          content: Text(
            'Registration successful! Please verify your account before logging in.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.pushReplacementNamed(context, '/login');
              },
              child: Text('OK'),
            ),
          ],
        ),
      );
    } catch (e) {
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Widget _buildRoleSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "SELECT YOUR ROLE",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.white.withOpacity(0.9),
            letterSpacing: 1.2,
          ),
        ),
        SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.3),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.2)),
          ),
          child: Row(
            children: ['user', 'owner', 'organizer'].map((role) {
              return Expanded(
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _formType = role;
                      if (_formType != 'owner') {
                        _locationCtrl.clear();
                        _latitude = null;
                        _longitude = null;
                      }
                    });
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: _formType == role
                          ? Color(0xFF4CAF50).withOpacity(0.9)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        role.toUpperCase(),
                        style: TextStyle(
                          color: _formType == role
                              ? Colors.white
                              : Colors.white.withOpacity(0.8),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildLocationField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'FUTSAL LOCATION',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.white.withOpacity(0.9),
            letterSpacing: 1.2,
          ),
        ),
        SizedBox(height: 8),
        TypeAheadField<Map<String, dynamic>>(
          controller: _locationCtrl,
          builder: (context, controller, focusNode) {
            return TextFormField(
              controller: controller,
              focusNode: focusNode,
              style: TextStyle(color: Colors.black),
              decoration: InputDecoration(
                hintText: 'Search address...',
                hintStyle: TextStyle(color: Colors.grey[600]),
                filled: true,
                fillColor: Colors.white,
                prefixIcon: Icon(Icons.search, color: Color(0xFF4CAF50)),
                suffixIcon: IconButton(
                  icon: Icon(Icons.my_location, color: Color(0xFF4CAF50)),
                  onPressed: _getLocation,
                  tooltip: "Use Current Location",
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.symmetric(
                  vertical: 16,
                  horizontal: 16,
                ),
              ),
              validator: (val) => val == null || val.isEmpty
                  ? 'Please select a location'
                  : null,
            );
          },
          suggestionsCallback: _getLocationSuggestions,
          itemBuilder: (context, suggestion) {
            return ListTile(
              leading: Icon(Icons.location_on, color: Color(0xFF4CAF50)),
              title: Text(suggestion['display_name']),
            );
          },
          onSelected: (suggestion) {
            setState(() {
              _locationCtrl.text = suggestion['display_name'];
              _latitude = double.tryParse(suggestion['lat'] ?? '');
              _longitude = double.tryParse(suggestion['lon'] ?? '');
              if (_latitude == null || _longitude == null) {
                _error = 'Invalid location coordinates';
              } else {
                _error = null;
              }
            });
          },
        ),
      ],
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool isPassword = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.white.withOpacity(0.9),
            letterSpacing: 1.2,
          ),
        ),
        SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: isPassword ? !_showPassword : false,
          style: TextStyle(color: Colors.black),
          decoration: InputDecoration(
            hintText: 'Enter ${label.toLowerCase()}',
            hintStyle: TextStyle(color: Colors.grey[600]),
            filled: true,
            fillColor: const Color.fromARGB(255, 175, 174, 174),
            prefixIcon: Icon(icon, color: Color(0xFF4CAF50)),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 16),
            suffixIcon: isPassword
                ? IconButton(
                    icon: Icon(
                      _showPassword ? Icons.visibility : Icons.visibility_off,
                      color: Color(0xFF4CAF50),
                    ),
                    onPressed: () {
                      setState(() {
                        _showPassword = !_showPassword;
                      });
                    },
                  )
                : null,
          ),
          validator: (val) {
            if (val == null || val.isEmpty) return 'This field is required';
            if (label == 'Email') {
              // Real email validation
              final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');

              if (!emailRegex.hasMatch(val))
                return 'Enter a valid email address';
            }
            if (label == 'Password' && val.length < 6)
              return 'Minimum 6 characters';
            if (label == 'Name' ||
                label == 'Futsal Name' ||
                label == 'Organization') {
              if (!RegExp(r'^[a-zA-Z ]+$').hasMatch(val)) {
                return 'Only alphabetical letters allowed';
              }
            }
            if (label == 'Phone Number') {
              if (val.length != 10)
                return 'Phone number must be exactly 10 digits';
              if (!RegExp(r'^\d{10}$').hasMatch(val))
                return 'Phone must be digits only';
            }
            if (label == 'Age' && int.tryParse(val) == null)
              return 'Invalid age';
            return null;
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background image
          Container(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/futsal.jpg'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          // Dark overlay
          Container(color: Colors.black.withOpacity(0.6)),

          SingleChildScrollView(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    SizedBox(height: 20),
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.black.withOpacity(0.4),
                      child: Icon(
                        Icons.sports_soccer,
                        size: 40,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 20),
                    Text(
                      'FU7SAL HUB',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.8,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Create your account',
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                    SizedBox(height: 30),

                    Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          _buildRoleSelector(),
                          SizedBox(height: 20),
                          _buildTextField(_nameCtrl, 'Name', Icons.person),
                          SizedBox(height: 20),
                          _buildTextField(_emailCtrl, 'Email', Icons.email),
                          SizedBox(height: 20),
                          _buildTextField(
                            _passCtrl,
                            'Password',
                            Icons.lock,
                            isPassword: true,
                          ),
                          SizedBox(height: 20),
                          _buildTextField(
                            _phoneCtrl,
                            'Phone Number',
                            Icons.phone,
                          ),
                          SizedBox(height: 20),

                          if (_formType == 'user') ...[
                            _buildTextField(_ageCtrl, 'Age', Icons.cake),
                          ] else if (_formType == 'owner') ...[
                            _buildTextField(
                              _extraCtrl,
                              'Futsal Name',
                              Icons.sports_soccer,
                            ),
                            SizedBox(height: 20),
                            _buildLocationField(),
                          ] else if (_formType == 'organizer') ...[
                            _buildTextField(
                              _extraCtrl,
                              'Organization',
                              Icons.business,
                            ),
                          ],

                          SizedBox(height: 30),

                          if (_error != null)
                            Container(
                              padding: EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.red.withOpacity(0.7),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.error_outline,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _error!,
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          SizedBox(height: 20),

                          _loading
                              ? CircularProgressIndicator(color: Colors.white)
                              : SizedBox(
                                  width: double.infinity,
                                  height: 50,
                                  child: ElevatedButton(
                                    onPressed: _submit,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Color(
                                        0xFF4CAF50,
                                      ).withOpacity(0.9),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Text(
                                      'SIGN UP',
                                      style: TextStyle(fontSize: 16),
                                    ),
                                  ),
                                ),

                          SizedBox(height: 20),

                          TextButton(
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => LoginScreen(),
                                ),
                              );
                            },
                            child: Text(
                              'Already have an account? Login',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
