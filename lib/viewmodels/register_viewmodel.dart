import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants.dart';

class RegisterViewModel extends ChangeNotifier {
  bool isLoading = false;
  String? error;
  bool success = false;

  Future<bool> register(String nomComplet, String email, String password) async {
    // Validation
    if (nomComplet.isEmpty || email.isEmpty || password.isEmpty) {
      error = 'Veuillez remplir tous les champs';
      notifyListeners();
      return false;
    }
    if (password.length < 6) {
      error = 'Mot de passe trop court (min. 6 car.)';
      notifyListeners();
      return false;
    }

    isLoading = true;
    error = null;
    notifyListeners();

    try {
      // Séparer nom complet en nom + prenom
      final parts  = nomComplet.trim().split(' ');
      final nom    = parts.first;
      final prenom = parts.length > 1 ? parts.sublist(1).join(' ') : nom;

      final response = await http.post(
        Uri.parse('$kBaseUrl/api/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nom':      nom,
          'prenom':   prenom,
          'email':    email,
          'password': password,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        success = true;
        return true;
      } else {
        error = 'Erreur serveur (${response.statusCode})';
        return false;
      }
    } catch (e) {
      error = 'Impossible de joindre le serveur.\nVérifiez que Spring Boot tourne.';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}