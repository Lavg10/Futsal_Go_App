import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../constants/api_constants.dart';

class TeamRegistrationForm extends StatefulWidget {
  final int tournamentId;

  const TeamRegistrationForm({Key? key, required this.tournamentId})
    : super(key: key);

  @override
  State<TeamRegistrationForm> createState() => _TeamRegistrationFormState();
}

class _TeamRegistrationFormState extends State<TeamRegistrationForm> {
  final _formKey = GlobalKey<FormState>();

  final _teamNameController = TextEditingController();
  final _captainNameController = TextEditingController();
  final _coachNameController = TextEditingController();
  final _contactController = TextEditingController();
  final _locationController = TextEditingController();

  @override
  void dispose() {
    _teamNameController.dispose();
    _captainNameController.dispose();
    _coachNameController.dispose();
    _contactController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      final data = {
        'team_name': _teamNameController.text.trim(),
        'captain_name': _captainNameController.text.trim(),
        'coach_name': _coachNameController.text.trim(),
        'contact': _contactController.text.trim(),
        'location': _locationController.text.trim(),
        'tournament_id': widget.tournamentId.toString(),
      };

      try {
        final url = Uri.parse('$baseUrl/tournaments/register');

        print('Sending data: ' + data.toString());
        final response = await http.post(
          url,
          body: data,
          headers: {'Accept': 'application/json'},
        );
        print('Response status: ' + response.statusCode.toString());
        print('Response body: ' + response.body);
        if (response.statusCode == 201 || response.statusCode == 200) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Team "${data['team_name']}" registered!')),
          );
          Navigator.pop(context, true); // Close the form and return success
        } else {
          throw Exception('Failed to register team: ${response.body}');
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Registration failed: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Team Registration')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                TextFormField(
                  controller: _teamNameController,
                  decoration: const InputDecoration(
                    labelText: 'Team Name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Enter team name'
                      : !RegExp(r'^[a-zA-Z ]+$').hasMatch(value)
                      ? 'Only alphabetical letters allowed'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _captainNameController,
                  decoration: const InputDecoration(
                    labelText: 'Captain Name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Enter captain name'
                      : !RegExp(r'^[a-zA-Z ]+$').hasMatch(value)
                      ? 'Only alphabetical letters allowed'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _coachNameController,
                  decoration: const InputDecoration(
                    labelText: 'Coach Name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Enter coach name'
                      : !RegExp(r'^[a-zA-Z ]+$').hasMatch(value)
                      ? 'Only alphabetical letters allowed'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _contactController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Contact Number',
                    border: OutlineInputBorder(),
                  ),
                  // validator: (value) => value == null || value.length < 8
                  //     ? 'Enter valid contact'
                  //     : null,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Enter contact number';
                    } else if (!RegExp(r'^\d{10}$').hasMatch(value)) {
                      return 'Enter valid 10-digit number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _locationController,
                  decoration: const InputDecoration(
                    labelText: 'Team Location',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Enter location'
                      : !RegExp(r'^[a-zA-Z ]+$').hasMatch(value)
                      ? 'Only alphabetical letters allowed'
                      : null,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _submitForm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Register',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
