// Compatibilité avec l'ancien code — utilise AppStorage en dessous.
export '../core/storage.dart' show AppStorage;

import 'package:shared_preferences/shared_preferences.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';

class TokenStorage {
  static const _key = 'auth_token';

  static Future<void> save(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, token);
  }

  static Future<String?> get() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  static Future<Map<String, dynamic>?> getUser() async {
    final token = await get();
    if (token == null) return null;
    try {
      final jwt = JWT.decode(token);
      return {
        'email':  jwt.payload['sub'],
        'nom':    jwt.payload['nom'],
        'prenom': jwt.payload['prenom'],
      };
    } catch (_) {
      return null;
    }
  }
}
