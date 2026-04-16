import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/token_storage.dart';
import '../constants.dart';

class LoginViewModel extends ChangeNotifier {
  bool isLoading = false;
  String? error;

  Future<bool> login(String email, String password) async {
    if (email.isEmpty || password.isEmpty) {
      error = 'Veuillez remplir tous les champs';
      notifyListeners();
      return false;
    }

    isLoading = true;
    error = null;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse('$kBaseUrl/api/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email':    email,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await TokenStorage.save(data['token']);
        return true;
      } else {
        final err = jsonDecode(response.body);
        error = err['error'] ?? 'Identifiants incorrects';
        return false;
      }
    } catch (e) {
      error = 'Impossible de joindre le serveur';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}