import 'dart:convert';
import '../core/api_client.dart';
import '../core/storage.dart';
import '../models/filiere.dart';

class AuthService {

  static Future<String?> login(String email, String password) async {
    try {
      final response = await ApiClient.post(
        '/api/auth/login',
        {'email': email, 'password': password},
        skipAuth: true, // ← ne pas intercepter le 401 du login
      );

      print('[AuthService] login status   : ${response.statusCode}');
      print('[AuthService] login response : ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;

        final token      = data['token']      as String;
        final etudiantId = (data['etudiantId'] as num?)?.toInt() ?? 0;
        final filiereId  = (data['filiereId']  as num?)?.toInt() ?? 0;
        final role       = (data['role']        as String?)
            ?.replaceAll('ROLE_', '')
            .toUpperCase()
            ?? 'ETUDIANT';

        print('[AuthService] etudiantId : $etudiantId');
        print('[AuthService] filiereId  : $filiereId');
        print('[AuthService] role       : $role');

        await AppStorage.saveSession(
          token:      token,
          etudiantId: etudiantId,
          filiereId:  filiereId,
          role:       role,
        );

        return null; // succès
      }

      // Erreur serveur
      try {
        final err = jsonDecode(response.body) as Map<String, dynamic>;
        return err['error'] as String?
            ?? err['message'] as String?
            ?? 'Identifiants incorrects';
      } catch (_) {
        return 'Identifiants incorrects (${response.statusCode})';
      }

    } on NetworkException catch (e) {
      return e.message;
    } catch (e) {
      print('[AuthService] login exception : $e');
      return 'Erreur inattendue : $e';
    }
  }

  static Future<String?> register({
    required String nom,
    required String prenom,
    required String email,
    required String password,
    required int filiereId,
  }) async {
    try {
      final response = await ApiClient.post(
        '/api/auth/register',
        {
          'nom':      nom,
          'prenom':   prenom,
          'email':    email,
          'password': password,
          'filiereId': filiereId,
        },
        skipAuth: true,
      );

      print('[AuthService] register status   : ${response.statusCode}');
      print('[AuthService] register response : ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        return null; // succès
      }

      try {
        final err = jsonDecode(response.body) as Map<String, dynamic>;
        return err['error'] as String?
            ?? err['message'] as String?
            ?? 'Erreur lors de l\'inscription';
      } catch (_) {
        return 'Erreur serveur (${response.statusCode})';
      }

    } on NetworkException catch (e) {
      return e.message;
    } catch (e) {
      print('[AuthService] register exception : $e');
      return 'Erreur inattendue : $e';
    }
  }

  static Future<List<Filiere>> getFilieres() async {
    final response = await ApiClient.get('/api/auth/filieres');

    print('[AuthService] getFilieres status : ${response.statusCode}');
    print('[AuthService] getFilieres body   : ${response.body}');

    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .map((e) => Filiere.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception(
        'Impossible de charger les filières (${response.statusCode})');
  }

  static Future<void> logout() => AppStorage.clear();
}