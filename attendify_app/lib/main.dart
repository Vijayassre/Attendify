
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'login.dart';
import 'dashboard.dart';

import 'dart:convert';
import 'package:http/http.dart' as http;

void main() {
  runApp(const Attendify());
}

class Attendify extends StatelessWidget {
  const Attendify({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Attendify',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
        ),
        useMaterial3: true,
      ),
      home: const SessionChecker(),
    );
  }
}

class SessionChecker extends StatefulWidget {
  const SessionChecker({super.key});

  @override
  State<SessionChecker> createState() => _SessionCheckerState();
}

class _SessionCheckerState extends State<SessionChecker> {
  final storage = const FlutterSecureStorage();

  late Future<String?> sessionFuture;

  @override
  void initState() {
    super.initState();
    sessionFuture = storage.read(key: 'session_id');
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: sessionFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final sessionId = snapshot.data;

        if (sessionId == null || sessionId.isEmpty) {
          return const LoginScreen();
        }

        return SessionDashboard(sessionId: sessionId);
      },
    );
  }
}

class SessionDashboard extends StatefulWidget {
  final String sessionId;

  const SessionDashboard({
    super.key,
    required this.sessionId,
  });

  @override
  State<SessionDashboard> createState() => _SessionDashboardState();
}

class _SessionDashboardState extends State<SessionDashboard> {
  late Future<Map<String, dynamic>?> profileFuture;

  final String profileUrl =
      'https://attendify.noconfig.online/api/profile.php';

  @override
  void initState() {
    super.initState();
    profileFuture = loadProfile();
  }

  Future<Map<String, dynamic>?> loadProfile() async {
    try {
      final response = await httpGetProfile();

      if (response['success'] == true && response['user'] != null) {
        return Map<String, dynamic>.from(response['user']);
      }

      await const FlutterSecureStorage().delete(key: 'session_id');
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<Map<String, dynamic>> httpGetProfile() async {
    final response = await http.get(
      Uri.parse(profileUrl),
      headers: {
        'Authorization': 'Bearer ${widget.sessionId}',
      },
    );

    if (response.statusCode != 200) {
      return {'success': false};
    }

    return Map<String, dynamic>.from(
      jsonDecode(response.body),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: profileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final user = snapshot.data;

        if (user == null) {
          return const LoginScreen();
        }

        return DashboardScreen(
          name: user['name'].toString(),
          email: user['email'].toString(),
          role: user['role'].toString(),
          sessionId: widget.sessionId,
        );
      },
    );
  }
}
