
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool isLoading = false;
  bool showPassword = false;
  bool showConfirmPassword = false;

  static const Color primaryColor = Color(0xFF603BC0);
  static const Color darkPurple = Color(0xFF382078);
  static const Color backgroundColor = Color(0xFFF8F6FF);

  final String apiUrl =
      'https://attendify.noconfig.online/api/register.php';

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> registerUser() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;

    if (name.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      showMessage('Please fill in all fields.');
      return;
    }

    if (!email.contains('@') || !email.contains('.')) {
      showMessage('Please enter a valid email address.');
      return;
    }

    if (password.length < 8) {
      showMessage(
        'Password must contain at least 8 characters.',
      );
      return;
    }

    if (password != confirmPassword) {
      showMessage('Passwords do not match.');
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
          'name': name,
          'email': email,
          'password': password,
          'confirm_password': confirmPassword,
        }),
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 201 &&
          data['success'] == true) {
        showMessage('Registration successful! Please login.');
        Navigator.pop(context);
      } else {
        showMessage(
          data['message'] ?? 'Registration failed.',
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
    bool isConfirmPassword = false,
  }) {
    final isHidden = isPassword
        ? !showPassword
        : isConfirmPassword
        ? !showConfirmPassword
        : false;

    return TextField(
      controller: controller,
      obscureText: (isPassword || isConfirmPassword) && isHidden,
      keyboardType: label == 'Email Address'
          ? TextInputType.emailAddress
          : TextInputType.text,
      decoration: InputDecoration(
        hintText: label,
        hintStyle: const TextStyle(
          color: Color(0xFF85819A),
          fontSize: 15,
        ),
        prefixIcon: Container(
          margin: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xFFF0EBFC),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            color: primaryColor,
            size: 21,
          ),
        ),
        suffixIcon: isPassword || isConfirmPassword
            ? IconButton(
          icon: Icon(
            isHidden
                ? Icons.visibility
                : Icons.visibility_off,
            color: primaryColor,
            size: 21,
          ),
          onPressed: () {
            setState(() {
              if (isPassword) {
                showPassword = !showPassword;
              } else {
                showConfirmPassword =
                !showConfirmPassword;
              }
            });
          },
        )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: Color(0xFFE2D9F5),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: Color(0xFFE2D9F5),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: primaryColor,
            width: 1.6,
          ),
        ),
      ),
    );
  }

  Widget buildHeader() {
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: primaryColor,
                size: 27,
              ),
            ),
            const Expanded(
              child: Text(
                'Create Account',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: darkPurple,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
        const SizedBox(height: 3),
        const Icon(
          Icons.person_add_alt_1_rounded,
          color: primaryColor,
          size: 43,
        ),
        const SizedBox(height: 3),
        const Text(
          'Join Attendify',
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w900,
            color: darkPurple,
          ),
        ),
        const SizedBox(height: 3),
        const Text(
          'WORKSHOP ATTENDANCE & CERTIFICATE',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: Color(0xFF625A7D),
          ),
        ),
      ],
    );
  }

  Widget buildRegisterCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: darkPurple.withValues(alpha: 0.09),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Create Your Account',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w900,
              color: darkPurple,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Enter your details to get started.',
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF77728C),
            ),
          ),
          const SizedBox(height: 17),

          buildInputField(
            controller: nameController,
            label: 'Full Name',
            icon: Icons.person_outline_rounded,
          ),

          const SizedBox(height: 11),

          buildInputField(
            controller: emailController,
            label: 'Email Address',
            icon: Icons.email_outlined,
          ),

          const SizedBox(height: 11),

          buildInputField(
            controller: passwordController,
            label: 'Password',
            icon: Icons.lock_outline_rounded,
            isPassword: true,
          ),

          const SizedBox(height: 11),

          buildInputField(
            controller: confirmPasswordController,
            label: 'Confirm Password',
            icon: Icons.lock_reset_rounded,
            isConfirmPassword: true,
          ),

          const SizedBox(height: 8),

          const Text(
            'Password must contain at least 8 characters.',
            style: TextStyle(
              fontSize: 11,
              color: Color(0xFF77728C),
            ),
          ),

          const SizedBox(height: 13),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFF2EEFC),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  color: primaryColor,
                  size: 23,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'New accounts are registered as Participants.',
                    style: TextStyle(
                      fontSize: 12,
                      color: darkPurple,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 15),

          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: isLoading ? null : registerUser,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor:
                primaryColor.withValues(alpha: 0.6),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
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
                  Icon(Icons.person_add_alt_1_rounded),
                  SizedBox(width: 10),
                  Text(
                    'CREATE ACCOUNT',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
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
      resizeToAvoidBottomInset: true,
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
                  vertical: 5,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 440,
                      minHeight: constraints.maxHeight - 10,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        buildHeader(),
                        const SizedBox(height: 10),
                        buildRegisterCard(),
                        const SizedBox(height: 10),
                        const Text(
                          'Attendify  •  Workshop Management System',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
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
