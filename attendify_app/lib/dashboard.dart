
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'admin/attendance_management_screen.dart';
import 'admin/workshop_management_screen.dart';
import 'participant/my_workshops_screen.dart';
import 'participant/workshop_list_screen.dart';
import 'login.dart';

class DashboardScreen extends StatefulWidget {
  final String name;
  final String email;
  final String role;
  final String sessionId;

  const DashboardScreen({
    super.key,
    required this.name,
    required this.email,
    required this.role,
    required this.sessionId,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late String name;
  late String role;

  final storage = const FlutterSecureStorage();

  bool isLoading = true;
  bool isLoggingOut = false;

  static const Color primaryColor = Color(0xFF603BC0);
  static const Color darkPurple = Color(0xFF382078);
  static const Color backgroundColor = Color(0xFFF8F6FF);

  final String baseUrl =
      'https://attendify.noconfig.online/api';

  bool get isAdmin => role.toLowerCase() == 'admin';

  @override
  void initState() {
    super.initState();

    name = widget.name;
    role = widget.role;

    loadProfile();
  }

  Future<void> loadProfile() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/profile.php'),
        headers: {
          'Authorization': 'Bearer ${widget.sessionId}',
        },
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200 &&
          data['success'] == true) {
        final user = data['user'];

        setState(() {
          name = user['name'].toString();
          role = user['role'].toString();
        });
      } else {
        showMessage('Unable to load profile.');
      }
    } catch (e) {
      if (mounted) {
        showMessage('Could not connect to the server.');
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> logoutUser() async {
    setState(() {
      isLoggingOut = true;
    });

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/logout.php'),
        headers: {
          'Authorization': 'Bearer ${widget.sessionId}',
        },
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200 &&
          data['success'] == true) {
        await storage.delete(key: 'session_id');

        if (!mounted) return;

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => const LoginScreen(),
          ),
              (route) => false,
        );
      } else {
        showMessage(data['message'] ?? 'Logout failed.');
      }
    } catch (e) {
      if (mounted) {
        showMessage('Unable to connect to the server.');
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoggingOut = false;
        });
      }
    }
  }

  Widget buildRoleBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isAdmin
                ? Icons.admin_panel_settings_rounded
                : Icons.person_rounded,
            color: primaryColor,
            size: 19,
          ),
          const SizedBox(width: 8),
          Text(
            isAdmin ? 'WORKSHOP ADMIN' : 'PARTICIPANT',
            style: const TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildWelcomeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF8060D4),
            Color(0xFF4C2B9B),
          ],
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'WORKSHOP ATTENDANCE & CERTIFICATE',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isAdmin
                ? 'Welcome, Admin!'
                : 'Welcome, Participant!',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 27,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 15),
          buildRoleBadge(),
        ],
      ),
    );
  }

  Widget buildActionButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        elevation: 2,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 17,
              vertical: 19,
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0EBFC),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(
                    icon,
                    color: primaryColor,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: darkPurple,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF85819A),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: primaryColor,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget buildDashboardActions() {
    if (!isAdmin) {
      return Column(
        children: [
          buildActionButton(
            title: 'Available Workshops',
            subtitle: 'Explore and enrol in workshops',
            icon: Icons.event_available_rounded,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                  const WorkshopListScreen(),
                ),
              );
            },
          ),
          buildActionButton(
            title: 'My Workshops',
            subtitle: 'View enrolments and certificates',
            icon: Icons.workspace_premium_rounded,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                  const MyWorkshopsScreen(),
                ),
              );
            },
          ),
        ],
      );
    }

    return Column(
      children: [
        buildActionButton(
          title: 'Manage Workshops',
          subtitle: 'Create, edit and cancel workshops',
          icon: Icons.edit_calendar_rounded,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                const WorkshopManagementScreen(),
              ),
            );
          },
        ),
        buildActionButton(
          title: 'Manage Attendance',
          subtitle: 'Review and verify participants',
          icon: Icons.fact_check_rounded,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                const AttendanceManagementScreen(),
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: isLoading
          ? const Center(
        child: CircularProgressIndicator(
          color: primaryColor,
        ),
      )
          : Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF1ECFF),
              Color(0xFFFCFBFF),
              Color(0xFFF5F0FF),
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 440,
                      minHeight: constraints.maxHeight - 24,
                    ),
                    child: Column(
                      mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Attendify',
                                    style: TextStyle(
                                      fontSize: 29,
                                      fontWeight:
                                      FontWeight.w900,
                                      color: darkPurple,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Logout',
                                  onPressed: isLoggingOut
                                      ? null
                                      : logoutUser,
                                  icon: const Icon(
                                    Icons.logout_rounded,
                                    color: primaryColor,
                                    size: 27,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 18),

                            buildWelcomeCard(),

                            const SizedBox(height: 27),

                            Text(
                              isAdmin
                                  ? 'Admin Dashboard'
                                  : 'Participant Dashboard',
                              style: const TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w900,
                                color: darkPurple,
                              ),
                            ),

                            const SizedBox(height: 5),

                            Text(
                              isAdmin
                                  ? 'Manage your workshops and attendance.'
                                  : 'Discover workshops and track your progress.',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF77728C),
                              ),
                            ),

                            const SizedBox(height: 22),

                            buildDashboardActions(),

                            const SizedBox(height: 5),

                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: OutlinedButton.icon(
                                onPressed: isLoggingOut
                                    ? null
                                    : logoutUser,
                                icon: isLoggingOut
                                    ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child:
                                  CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                                    : const Icon(
                                  Icons.logout_rounded,
                                ),
                                label: Text(
                                  isLoggingOut
                                      ? 'Logging out...'
                                      : 'LOGOUT',
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: primaryColor,
                                  side: const BorderSide(
                                    color: primaryColor,
                                    width: 1.3,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius.circular(15),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const Padding(
                          padding: EdgeInsets.only(top: 18),
                          child: Text(
                            'Attendify  •  Workshop Management System',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF85819A),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
