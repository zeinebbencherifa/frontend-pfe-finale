import 'dart:convert';
import '../core/api_client.dart';
import '../models/course_material.dart';
import '../models/summary_dto.dart';

class SummaryService {

  /// Génère (ou regénère) le résumé IA via POST.
  static Future<String> getOrGenerateSummary(int coursId) async {
    final response = await ApiClient.postLong(
      '/api/summary/generate/$coursId',
      {},
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) {
        return (data['resume'] as String?) ?? '';
      }
      if (data is String) return data;
      return '';
    }
    try {
      final err = jsonDecode(response.body);
      if (err is Map<String, dynamic>) {
        throw Exception(err['error'] ?? err['message'] ?? 'Erreur résumé');
      }
    } catch (_) {}
    throw Exception('Erreur serveur (${response.statusCode})');
  }

  /// Récupère le résumé déjà sauvegardé (sans regénérer).
  static Future<String?> getSavedSummary(int coursId) async {
    final response = await ApiClient.get('/api/summary/$coursId');
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) {
        final resume = data['resume'] as String? ?? '';
        return resume.startsWith('❌') ? null : resume;
      }
    }
    return null;
  }

  /// Récupère tous les fichiers d'une matière.
  static Future<List<CoursMaterial>> getFichiersByMatiere(int matiereId) async {
    final response =
        await ApiClient.get('/api/summary/matiere/$matiereId');
    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .map((e) => CoursMaterial.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Erreur chargement fichiers (${response.statusCode})');
  }

  /// Récupère tous les résumés générés de l'étudiant connecté.
  static Future<List<SummaryDto>> getAllSummaries() async {
    final response = await ApiClient.get('/api/summary/all');
    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .map((e) => SummaryDto.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Erreur chargement résumés (${response.statusCode})');
  }
}
