import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiService {
  static const String baseUrl =
      'https://attendify.noconfig.online/api';

  static const FlutterSecureStorage storage =
    FlutterSecureStorage();

  // Retrieve the saved login session
  static Future<String?> getToken() async {
    return await storage.read(key: 'session_id');
  }

  // GET request
  static Future<Map<String, dynamic>> get(
      String endpoint,
      ) async {
    final token = await getToken();

    final response = await http.get(
      Uri.parse('$baseUrl/$endpoint'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );

    return _handleResponse(response);
  }

  // POST request
  static Future<Map<String, dynamic>> post(
      String endpoint,
      Map<String, dynamic> data,
      ) async {
    final token = await getToken();

    final response = await http.post(
      Uri.parse('$baseUrl/$endpoint'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(data),
    );

    return _handleResponse(response);
  }

// Handle API responses
static Map<String, dynamic> _handleResponse(
http.Response response,
) {
  debugPrint('API URL: ${response.request?.url}');
  debugPrint('API STATUS: ${response.statusCode}');
  debugPrint('API RESPONSE: ${response.body}');

  if (response.body
      .trim()
      .isEmpty) {
    throw Exception('The server returned an empty response.');
  }

  final Map<String, dynamic> result =
  jsonDecode(response.body);

  if (response.statusCode >= 200 &&
      response.statusCode < 300) {
    return result;
  }

  throw Exception(
    result['message'] ?? 'Something went wrong.',
  );
  }
}