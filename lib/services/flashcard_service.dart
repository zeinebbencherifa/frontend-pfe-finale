import 'dart:convert';
import '../core/api_client.dart';
import '../models/flashcard_dto.dart';

class FlashcardService {

  // ── Obtenir ou générer ────────────────────────────────────────────────────

  static Future<FlashcardResponse> getOrGenerate({
    required int matiereId,
    List<String> selectedFilenames = const [],
  }) async {
    print('[FlashcardService] getOrGenerate matiereId=$matiereId');
    print('[FlashcardService] filenames=$selectedFilenames');

    final response = await ApiClient.postLong(
      '/api/flashcards/generate',
      {
        'matiereId':         matiereId,
        'selectedFilenames': selectedFilenames,
      },
    );

    print('[FlashcardService] generate status=${response.statusCode}');
    print('[FlashcardService] generate body=${response.body}');

    if (response.statusCode == 200) {
      return FlashcardResponse.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>);
    }
    if (response.statusCode == 400) {
      final err = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(err['error'] ?? 'Erreur génération');
    }
    throw Exception('Erreur serveur (${response.statusCode})');
  }

  // ── Regénérer (forcer) ────────────────────────────────────────────────────

  static Future<FlashcardResponse> regenerate({
    required int matiereId,
    List<String> selectedFilenames = const [],
  }) async {
    print('[FlashcardService] regenerate matiereId=$matiereId');

    final response = await ApiClient.postLong(
      '/api/flashcards/regenerate',
      {
        'matiereId':         matiereId,
        'selectedFilenames': selectedFilenames,
      },
    );

    print('[FlashcardService] regenerate status=${response.statusCode}');
    print('[FlashcardService] regenerate body=${response.body}');

    if (response.statusCode == 200) {
      return FlashcardResponse.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>);
    }
    if (response.statusCode == 400) {
      final err = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(err['error'] ?? 'Erreur regénération');
    }
    throw Exception('Erreur serveur (${response.statusCode})');
  }

  // ── Vérifier si des flashcards existent ──────────────────────────────────

  static Future<bool> hasFlashcards(int matiereId) async {
    try {
      final response =
          await ApiClient.get('/api/flashcards/exists?matiereId=$matiereId');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['exists'] as bool? ?? false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  // ── Vérifier si les fichiers sont identiques ──────────────────────────────

  static Future<bool> checkSameFiles({
    required int matiereId,
    required List<String> selectedFilenames,
  }) async {
    try {
      final response = await ApiClient.post(
        '/api/flashcards/check-files',
        {
          'matiereId':         matiereId,
          'selectedFilenames': selectedFilenames,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['sameFiles'] as bool? ?? false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  // ── Récupérer les flashcards existantes ───────────────────────────────────

  static Future<FlashcardResponse> getMesFlashcards(int matiereId) async {
    print('[FlashcardService] getMes matiereId=$matiereId');

    final response = await ApiClient.get('/api/flashcards/matiere/$matiereId');

    print('[FlashcardService] getMes status=${response.statusCode}');

    if (response.statusCode == 200) {
      return FlashcardResponse.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw Exception('Aucune flashcard trouvée');
  }

  // ── Documents disponibles ─────────────────────────────────────────────────

  static Future<List<String>> getDocuments(int matiereId) async {
    final response =
        await ApiClient.get('/api/flashcards/documents?matiereId=$matiereId');

    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list.map((e) => e.toString()).toList();
    }
    throw Exception('Erreur chargement documents');
  }
}
