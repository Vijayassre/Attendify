
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'register.dart';
import 'dashboard.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final storage = const FlutterSecureStorage();

  bool isLoading = false;
  bool showPassword = false;

  final String apiUrl =
      'https://attendify.noconfig.online/api/login.php';

  static const Color primaryColor = Color(0xFF603BC0);
  static const Color darkPurple = Color(0xFF382078);
  static const Color backgroundColor = Color(0xFFF8F6FF);

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> loginUser() async {
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      showMessage('Please enter your email and password.');
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200 &&
          data['success'] == true) {
        final user = data['user'];
        final sessionId = data['session_id'];

        if (user == null || sessionId == null) {
          showMessage('User information or session not received.');
          return;
        }

        await storage.write(
          key: 'session_id',
          value: sessionId.toString(),
        );

        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) =>
                DashboardScreen(
                  name: user['name'].toString(),
                  email: user['email'].toString(),
                  role: user['role'].toString(),
                  sessionId: sessionId.toString(),
                ),
          ),
        );
      } else {
        showMessage(
          data['message'] ?? 'Login failed. Please try again.',
        );
      }
    } catch (e) {
      if (mounted) {
        showMessage(
          'Unable to connect to the server. Please try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Widget buildInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword && !showPassword,
      keyboardType: isPassword
          ? TextInputType.visiblePassword
          : TextInputType.emailAddress,
      decoration: InputDecoration(
        hintText: label,
        hintStyle: const TextStyle(
          color: Color(0xFF85819A),
        ),
        prefixIcon: Container(
          margin: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: const Color(0xFFF0EBFC),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: primaryColor),
        ),
        suffixIcon: isPassword
            ? IconButton(
          icon: Icon(
            showPassword
                ? Icons.visibility_off
                : Icons.visibility,
            color: Colors.grey,
          ),
          onPressed: () {
            setState(() {
              showPassword = !showPassword;
            });
          },
        )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: Color(0xFFE2D9F5),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: Color(0xFFE2D9F5),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: primaryColor,
            width: 1.8,
          ),
        ),
      ),
    );
  }

  // Compact header without extra decorative icons
  Widget buildHeader() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: primaryColor.withValues(alpha: 0.12),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(
            Icons.event_available_rounded,
            size: 43,
            color: primaryColor,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Attendify',
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w900,
            color: darkPurple,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'WORKSHOP ATTENDANCE &',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Color(0xFF625A7D),
            letterSpacing: 1.1,
          ),
        ),
        const Text(
          'CERTIFICATE SYSTEM',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Color(0xFF625A7D),
            letterSpacing: 1.1,
          ),
        ),
      ],
    );
  }

  Widget buildLoginCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: darkPurple.withValues(alpha: 0.09),
            blurRadius: 25,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Welcome Back!',
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w900,
              color: darkPurple,
            ),
          ),

          const SizedBox(height: 5),

          const Text(
            'Sign in to continue to Attendify.',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF77728C),
            ),
          ),

          const SizedBox(height: 20),

          buildInputField(
            controller: emailController,
            label: 'Email Address',
            icon: Icons.email_outlined,
          ),

          const SizedBox(height: 14),

          buildInputField(
            controller: passwordController,
            label: 'Password',
            icon: Icons.lock_outline_rounded,
            isPassword: true,
          ),

          const SizedBox(height: 20),

          SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: isLoading ? null : loginUser,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor:
                primaryColor.withValues(alpha: 0.6),
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(17),
                ),
              ),
              child: isLoading
                  ? const CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2.5,
              )
                  : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.login_rounded, size: 23),
                  SizedBox(width: 12),
                  Text(
                    'Login',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 15),

          const Row(
            children: [
              Expanded(
                child: Divider(color: Color(0xFFDCD5EC)),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 13),
                child: Text(
                  'or',
                  style: TextStyle(
                    color: Color(0xFF77728C),
                    fontSize: 15,
                  ),
                ),
              ),
              Expanded(
                child: Divider(color: Color(0xFFDCD5EC)),
              ),
            ],
          ),

          const SizedBox(height: 15),

          OutlinedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const RegisterScreen(),
                ),
              );
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: primaryColor,
              side: const BorderSide(
                color: Color(0xFF8062D8),
                width: 1.5,
              ),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(17),
              ),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.person_add_alt_1_rounded),
                SizedBox(width: 12),
                Text(
                  'Create Account',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 15),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFF2EEFC),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.groups_rounded,
                  color: primaryColor,
                  size: 21,
                ),
                SizedBox(width: 9),
                Flexible(
                  child: Text(
                    'For Participants and Workshop Admins',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF625A7D),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: Container(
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
                  horizontal: 18,
                  vertical: 8,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 440,
                      minHeight: constraints.maxHeight - 16,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        buildHeader(),
                        const SizedBox(height: 12),
                        buildLoginCard(),
                        const SizedBox(height: 12),
                        const Text(
                          'Attendify  •  Workshop Management System',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF85819A),
                            fontWeight: FontWeight.w500,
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
