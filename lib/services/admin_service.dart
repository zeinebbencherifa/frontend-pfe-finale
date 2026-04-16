import 'dart:convert';
import '../core/api_client.dart';
import '../models/filiere.dart';
import '../models/matiere.dart';
import '../models/etudiant_stats.dart';

class AdminService {
  // ── Étudiants ──────────────────────────────────────────────
  static Future<List<EtudiantStats>> getEtudiants() async {
    final response = await ApiClient.get('/api/admin/stats/etudiants');
    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .map((e) => EtudiantStats.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Erreur (${response.statusCode})');
  }

  static Future<EtudiantStats> getEtudiant(int id) async {
    final response = await ApiClient.get('/api/admin/stats/etudiants/$id');
    if (response.statusCode == 200) {
      return EtudiantStats.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw Exception('Erreur (${response.statusCode})');
  }

  // ── Filières ───────────────────────────────────────────────
  static Future<List<Filiere>> getFilieres() async {
    final response = await ApiClient.get('/api/admin/filieres');
    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .map((e) => Filiere.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Erreur (${response.statusCode})');
  }

  static Future<Filiere> createFiliere(String nom, String? description) async {
    final response = await ApiClient.post('/api/admin/filieres', {
      'name': nom,
    });
    if (response.statusCode == 200 || response.statusCode == 201) {
      return Filiere.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw Exception('Erreur (${response.statusCode})');
  }

  static Future<Filiere> updateFiliere(
      int id, String nom, String? description) async {
    final response = await ApiClient.put('/api/admin/filieres/$id', {
      'name': nom,
    });
    if (response.statusCode == 200) {
      return Filiere.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw Exception('Erreur (${response.statusCode})');
  }

  static Future<void> deleteFiliere(int id) async {
    final response = await ApiClient.delete('/api/admin/filieres/$id');
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Erreur (${response.statusCode})');
    }
  }

  // ── Matières ───────────────────────────────────────────────
  static Future<List<Matiere>> getMatieres(int filiereId) async {
    final response =
        await ApiClient.get('/api/admin/filieres/$filiereId/matieres');
    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .map((e) => Matiere.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Erreur (${response.statusCode})');
  }

  static Future<List<Matiere>> getMatieresByFiliere(int filiereId) async {
    final response =
        await ApiClient.get('/api/admin/filieres/$filiereId/matieres');
    print('[AdminService] getMatieresByFiliere url    : /api/admin/filieres/$filiereId/matieres');
    print('[AdminService] getMatieresByFiliere status : ${response.statusCode}');
    print('[AdminService] getMatieresByFiliere body   : ${response.body}');
    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      print('[AdminService] getMatieresByFiliere count  : ${list.length}');
      return list
          .map((e) => Matiere.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Erreur (${response.statusCode})');
  }

  static Future<Matiere> createMatiere({
    required int filiereId,
    required String nom,
    String? semestre,
  }) async {
    final response = await ApiClient.post(
        '/api/admin/filieres/$filiereId/matieres', {
      'name':     nom,
      'semester': semestre ?? '',
    });
    if (response.statusCode == 200 || response.statusCode == 201) {
      return Matiere.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw Exception('Erreur (${response.statusCode})');
  }

  static Future<Matiere> updateMatiere(
      int id, String nom, String? semestre) async {
    final response = await ApiClient.put('/api/admin/matieres/$id', {
      'name':     nom,
      'semester': semestre ?? '',
    });
    if (response.statusCode == 200) {
      return Matiere.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw Exception('Erreur (${response.statusCode})');
  }

  static Future<void> deleteMatiere(int id) async {
    final response = await ApiClient.delete('/api/admin/matieres/$id');
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Erreur (${response.statusCode})');
    }
  }
}
