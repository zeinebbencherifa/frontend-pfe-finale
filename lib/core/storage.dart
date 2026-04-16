import 'package:shared_preferences/shared_preferences.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';

class AppStorage {
  static const _tokenKey      = 'auth_token';
  static const _etudiantIdKey = 'etudiant_id';
  static const _filiereIdKey  = 'filiere_id';
  static const _roleKey       = 'role';

  // ── Sauvegarde complète de la session ──────────────────────
  static Future<void> saveSession({
    required String token,
    required int etudiantId,
    int? filiereId,
    String role = 'ETUDIANT',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setInt(_etudiantIdKey, etudiantId);
    if (filiereId != null) await prefs.setInt(_filiereIdKey, filiereId);
    await prefs.setString(_roleKey, role);
  }

  // ── Getters ────────────────────────────────────────────────
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future<int?> getEtudiantId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_etudiantIdKey);
  }

  static Future<int?> getFiliereId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_filiereIdKey);
  }

  static Future<String?> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_roleKey);
  }

  // ── Infos utilisateur depuis le JWT ───────────────────────
  static Future<Map<String, dynamic>?> getUserInfo() async {
    final token = await getToken();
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

  // ── Extraire le rôle depuis le JWT ────────────────────────
  static String extractRole(String token) {
    try {
      final jwt = JWT.decode(token);
      // Spring Security peut exposer le rôle sous plusieurs formes
      final roles = jwt.payload['roles'];
      if (roles is List && roles.isNotEmpty) {
        final r = roles.first.toString().replaceAll('ROLE_', '');
        return r.toUpperCase();
      }
      final role = jwt.payload['role'] as String?;
      if (role != null) return role.replaceAll('ROLE_', '').toUpperCase();
    } catch (_) {}
    return 'ETUDIANT';
  }

  // ── Suppression ────────────────────────────────────────────
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_etudiantIdKey);
    await prefs.remove(_filiereIdKey);
    await prefs.remove(_roleKey);
  }
}
