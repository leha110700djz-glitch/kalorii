import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../storage/local_storage.dart';

class ApiClient {
  static Uri _u(String path) => Uri.parse('${AppConfig.apiBaseUrl}$path');

  static Future<Map<String, dynamic>> getJson(String path) async {
    final token = await LocalStorage.getToken();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    final resp = await http.get(_u(path), headers: headers).timeout(const Duration(seconds: 15));
    final body = resp.body.isEmpty ? '{}' : resp.body;
    final data = jsonDecode(body);
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return (data as Map).cast<String, dynamic>();
    }
    throw Exception('HTTP ${resp.statusCode}: $body');
  }

  static Future<Map<String, dynamic>> postJson(String path, Map<String, dynamic> payload) async {
    final token = await LocalStorage.getToken();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    final resp = await http
        .post(_u(path), headers: headers, body: jsonEncode(payload))
        .timeout(const Duration(seconds: 20));
    final body = resp.body.isEmpty ? '{}' : resp.body;
    final data = jsonDecode(body);
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return (data as Map).cast<String, dynamic>();
    }
    throw Exception('HTTP ${resp.statusCode}: $body');
  }

  static Future<Map<String, dynamic>> putJson(String path, Map<String, dynamic> payload) async {
    final token = await LocalStorage.getToken();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    final resp = await http
        .put(_u(path), headers: headers, body: jsonEncode(payload))
        .timeout(const Duration(seconds: 20));
    final body = resp.body.isEmpty ? '{}' : resp.body;
    final data = jsonDecode(body);
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return (data as Map).cast<String, dynamic>();
    }
    throw Exception('HTTP ${resp.statusCode}: $body');
  }

  static Future<Map<String, dynamic>> deleteJson(String path) async {
    final token = await LocalStorage.getToken();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    final resp = await http.delete(_u(path), headers: headers).timeout(const Duration(seconds: 20));
    final body = resp.body.isEmpty ? '{}' : resp.body;
    final data = jsonDecode(body);
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return (data as Map).cast<String, dynamic>();
    }
    throw Exception('HTTP ${resp.statusCode}: $body');
  }
}


