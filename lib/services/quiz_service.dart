import 'dart:convert';
import '../core/api_client.dart';
import '../models/quiz_generate_response.dart';
import '../models/quiz_historique.dart';

class QuizService {

  // ── Générer ou récupérer ───────────────────────────────────────────────────

  static Future<QuizGenerateResponse> getOrGenerateQuiz({
    required int matiereId,
    List<String> selectedFilenames = const [],
  }) async {
    print('[QuizService] generate matiereId=$matiereId');

    final response = await ApiClient.postLong(
      '/api/quiz/generate',
      {
        'matiereId':         matiereId,
        'selectedFilenames': selectedFilenames,
      },
    );

    print('[QuizService] generate status=${response.statusCode}');
    print('[QuizService] generate body=${response.body}');

    if (response.statusCode == 200) {
      return QuizGenerateResponse.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>);
    }
    if (response.statusCode == 400) {
      final err = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(err['error'] ?? 'Erreur génération');
    }
    throw Exception('Erreur serveur (${response.statusCode})');
  }

  // ── Regénérer (forcer) ────────────────────────────────────────────────────

  static Future<QuizGenerateResponse> regenerateQuiz({
    required int matiereId,
    List<String> selectedFilenames = const [],
  }) async {
    print('[QuizService] regenerate matiereId=$matiereId');

    final response = await ApiClient.postLong(
      '/api/quiz/regenerate',
      {
        'matiereId':         matiereId,
        'selectedFilenames': selectedFilenames,
      },
    );

    print('[QuizService] regenerate status=${response.statusCode}');
    print('[QuizService] regenerate body=${response.body}');

    if (response.statusCode == 200) {
      return QuizGenerateResponse.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>);
    }
    if (response.statusCode == 400) {
      final err = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(err['error'] ?? 'Erreur regénération');
    }
    throw Exception('Erreur serveur (${response.statusCode})');
  }

  // ── Vérifier si un quiz actif existe ──────────────────────────────────────

  static Future<bool> checkTemplateExists(int matiereId) async {
    try {
      print('[QuizService] checkExists matiereId=$matiereId');

      final response = await ApiClient.get(
          '/api/quiz/exists?matiereId=$matiereId');

      print('[QuizService] checkExists status=${response.statusCode}');
      print('[QuizService] checkExists body=${response.body}');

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
      print('[QuizService] checkSameFiles matiereId=$matiereId');
      print('[QuizService] files=$selectedFilenames');

      final response = await ApiClient.post(
        '/api/quiz/check-files',
        {
          'matiereId':         matiereId,
          'selectedFilenames': selectedFilenames,
        },
      );

      print('[QuizService] checkSameFiles status=${response.statusCode}');
      print('[QuizService] checkSameFiles body=${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['sameFiles'] as bool? ?? false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  // ── Charger un template (actif ou archivé) ────────────────────────────────

  static Future<QuizGenerateResponse> getTemplate(int templateId) async {
    print('[QuizService] getTemplate templateId=$templateId');

    final response = await ApiClient.get(
        '/api/quiz/template/$templateId');

    print('[QuizService] getTemplate status=${response.statusCode}');
    print('[QuizService] getTemplate body=${response.body}');

    if (response.statusCode == 200) {
      return QuizGenerateResponse.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw Exception('Quiz non trouvé');
  }

  // ── Repasser un quiz archivé (alias de getTemplate) ───────────────────────

  static Future<QuizGenerateResponse> retakeQuiz(int templateId) async {
    print('[QuizService] retakeQuiz templateId=$templateId');
    return getTemplate(templateId);
  }

  // ── Soumettre les réponses ────────────────────────────────────────────────
  //
  // Correspond à QuizSubmitDTO (backend) :
  //   templateId, score, total, answers[]
  //
  // AnswerDTO :
  //   questionId    → Long
  //   studentAnswer → String  (was: reponseEtudiant)
  //   correct       → boolean

  static Future<int> submitQuiz({
    required int                   templateId,
    required int                   score,
    required int                   total,
    required List<QuizQuestionDTO> questions,
    required Map<int, String>      userAnswers,
  }) async {
    final answers = questions.asMap().entries.map((entry) {
      final i        = entry.key;
      final q        = entry.value;
      final selected = userAnswers[i] ?? '';
      return {
        'questionId':    q.questionId,
        'studentAnswer': selected,                       // champ backend
        'correct':       selected == q.reponseCorrecte,  // comparaison A/B/C/D
      };
    }).toList();

    print('[QuizService] submit templateId=$templateId');
    print('[QuizService] submit score=$score/$total');

    final response = await ApiClient.post('/api/quiz/submit', {
      'templateId': templateId,
      'score':      score,
      'total':      total,
      'answers':    answers,
    });

    print('[QuizService] submit status=${response.statusCode}');
    print('[QuizService] submit body=${response.body}');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return (data['attemptId'] as num).toInt();
    }
    throw Exception('Erreur enregistrement : ${response.body}');
  }

  // ── Historique ────────────────────────────────────────────────────────────

  static Future<List<QuizHistorique>> getHistorique() async {
    print('[QuizService] getHistorique');

    final response = await ApiClient.get('/api/quiz/historique');

    print('[QuizService] historique status=${response.statusCode}');
    print('[QuizService] historique body=${response.body}');

    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .map((e) => QuizHistorique.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Erreur chargement historique');
  }

  // ── Documents disponibles ─────────────────────────────────────────────────

  static Future<List<String>> getDocuments(int matiereId) async {
    print('[QuizService] getDocuments matiereId=$matiereId');

    final response = await ApiClient.get(
        '/api/quiz/documents?matiereId=$matiereId');

    print('[QuizService] getDocuments status=${response.statusCode}');
    print('[QuizService] getDocuments body=${response.body}');

    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list.map((e) => e.toString()).toList();
    }
    if (response.statusCode == 400) {
      final err = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(err['error'] ?? 'Erreur documents');
    }
    throw Exception('Erreur serveur (${response.statusCode})');
  }
}
