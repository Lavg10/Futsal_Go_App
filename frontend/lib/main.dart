import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'controllers/owner_controller.dart';
import 'screens/login_screen.dart';
import 'screens/registration_screen.dart';
import 'screens/user_dashboard.dart';
import 'screens/owner_dashboard.dart';
import 'screens/organizer_dashboard.dart';
import 'screens/admin_dashboard.dart';

void main() {
  runApp(const FutsalApp());
}

class FutsalApp extends StatelessWidget {
  const FutsalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => OwnerController())],
      child: MaterialApp(
        title: 'Futsal Booking App',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(primarySwatch: Colors.green),
        home: const SplashScreen(),
        routes: {
          '/login': (_) => LoginScreen(),
          '/signup': (_) => SignUpScreen(),
          '/user': (_) => UserDashboard(),
          '/owner': (_) => OwnerDashboard(),
          '/organizer': (_) => OrganizerDashboard(),
          '/admin-dashboard': (_) => AdminDashboard(),
        },
      ),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final role = prefs.getString('role');

    if (token != null && role != null) {
      if (role == 'user') {
        Navigator.pushReplacementNamed(context, '/user');
      } else if (role == 'owner') {
        Navigator.pushReplacementNamed(context, '/owner');
      } else if (role == 'organizer') {
        Navigator.pushReplacementNamed(context, '/organizer');
      } else {
        Navigator.pushReplacementNamed(context, '/login');
      }
    } else {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
