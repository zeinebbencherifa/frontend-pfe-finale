// lib/services/planner_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants.dart';
import '../core/api_client.dart';
import '../core/storage.dart';
import '../models/study_session.dart';

class PlannerService {

  // ══════════════════════════════════════════════════════════════════════════
  //  SCHEDULE
  // ══════════════════════════════════════════════════════════════════════════

  // ── Générer le planning IA ─────────────────────────────────────────────────
  // POST /api/planner/generate
  static Future<List<StudySession>> generateSchedule(
      PlannerInput input) async {

    print('[PlannerService] generateSchedule');

    final response = await ApiClient.postLong(
      '/api/planner/generate',
      input.toJson(),
    );

    print('[PlannerService] generate status = ${response.statusCode}');
    print('[PlannerService] generate body   = ${response.body}');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final list = data['sessions'] as List<dynamic>;
      return list
          .map((e) => StudySession.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Erreur génération planning (${response.statusCode})');
  }

  // ── Réévaluer le planning ──────────────────────────────────────────────────
  // POST /api/planner/reevaluate
  static Future<List<StudySession>> reEvaluate(PlannerInput input) async {
    print('[PlannerService] reEvaluate');

    final response = await ApiClient.postLong(
      '/api/planner/reevaluate',
      input.toJson(),
    );

    print('[PlannerService] reevaluate status = ${response.statusCode}');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final list = data['sessions'] as List<dynamic>;
      return list
          .map((e) => StudySession.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Erreur réévaluation (${response.statusCode})');
  }

  // ── Récupérer toutes les sessions ──────────────────────────────────────────
  // GET /api/planner/sessions
  static Future<List<StudySession>> getAllSessions() async {
    print('[PlannerService] getAllSessions');

    final response = await ApiClient.get('/api/planner/sessions');

    print('[PlannerService] sessions status = ${response.statusCode}');

    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .map((e) => StudySession.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Erreur chargement sessions (${response.statusCode})');
  }

  // ── Récupérer les sessions d'une semaine ───────────────────────────────────
  // GET /api/planner/sessions/week?start=2025-04-21
  static Future<List<StudySession>> getSessionsForWeek(
      DateTime startOfWeek) async {
    final start = _formatDate(startOfWeek);
    print('[PlannerService] getSessionsForWeek start=$start');

    final response =
    await ApiClient.get('/api/planner/sessions/week?start=$start');

    print('[PlannerService] week sessions status = ${response.statusCode}');

    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .map((e) => StudySession.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Erreur chargement semaine (${response.statusCode})');
  }

  // ── Ajouter une session manuelle ───────────────────────────────────────────
  // POST /api/planner/sessions
  static Future<StudySession> addManualSession(StudySession session) async {
    print('[PlannerService] addManualSession');

    final response = await ApiClient.post(
      '/api/planner/sessions',
      session.toJson(),
    );

    print('[PlannerService] addSession status = ${response.statusCode}');

    if (response.statusCode == 200) {
      return StudySession.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw Exception('Erreur ajout session (${response.statusCode})');
  }

  // ── Marquer une session faite/non faite ────────────────────────────────────
  // PATCH /api/planner/sessions/{id}/toggle
  static Future<StudySession> toggleCompleted(int sessionId) async {
    print('[PlannerService] toggleCompleted id=$sessionId');

    final token = await AppStorage.getToken();
    final response = await http.patch(
      Uri.parse('$kBaseUrl/api/planner/sessions/$sessionId/toggle'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    ).timeout(const Duration(seconds: 30));

    print('[PlannerService] toggle status = ${response.statusCode}');

    if (response.statusCode == 200) {
      return StudySession.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw Exception('Erreur toggle session (${response.statusCode})');
  }

  // ── Supprimer une session ──────────────────────────────────────────────────
  // DELETE /api/planner/sessions/{id}
  static Future<void> deleteSession(int sessionId) async {
    print('[PlannerService] deleteSession id=$sessionId');

    final response =
    await ApiClient.delete('/api/planner/sessions/$sessionId');

    print('[PlannerService] delete status = ${response.statusCode}');

    if (response.statusCode != 200) {
      throw Exception('Erreur suppression session (${response.statusCode})');
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  DEADLINES
  // ══════════════════════════════════════════════════════════════════════════

  // ── Récupérer les échéances ────────────────────────────────────────────────
  // GET /api/planner/deadlines
  static Future<List<Deadline>> getDeadlines() async {
    print('[PlannerService] getDeadlines');

    final response = await ApiClient.get('/api/planner/deadlines');

    print('[PlannerService] deadlines status = ${response.statusCode}');

    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .map((e) => Deadline.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Erreur chargement échéances (${response.statusCode})');
  }

  // ── Ajouter une échéance ───────────────────────────────────────────────────
  // POST /api/planner/deadlines
  // Retourne isUrgent=true si l'examen est dans moins de 7 jours
  static Future<DeadlineResponse> addDeadline(DeadlineInput deadline) async {
    print('[PlannerService] addDeadline');

    final response = await ApiClient.post(
      '/api/planner/deadlines',
      deadline.toJson(),
    );

    print('[PlannerService] addDeadline status = ${response.statusCode}');
    print('[PlannerService] addDeadline body   = ${response.body}');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return DeadlineResponse(
        deadline: Deadline.fromJson(
            data['deadline'] as Map<String, dynamic>),
        isUrgent: data['isUrgent'] as bool? ?? false,
        daysLeft: (data['daysLeft'] as num?)?.toInt() ?? 0,
      );
    }
    throw Exception('Erreur ajout échéance (${response.statusCode})');
  }

  // ── Supprimer une échéance ─────────────────────────────────────────────────
  // DELETE /api/planner/deadlines/{id}
  static Future<void> deleteDeadline(int deadlineId) async {
    print('[PlannerService] deleteDeadline id=$deadlineId');

    final response =
    await ApiClient.delete('/api/planner/deadlines/$deadlineId');

    if (response.statusCode != 200) {
      throw Exception(
          'Erreur suppression échéance (${response.statusCode})');
    }
  }

  // ── Helper formatage date ──────────────────────────────────────────────────
  static String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

// ══════════════════════════════════════════════════════════════════════════════
//  MODÈLE RÉPONSE DEADLINE
// ══════════════════════════════════════════════════════════════════════════════

class DeadlineResponse {
  final Deadline deadline;
  final bool     isUrgent;
  final int      daysLeft;

  DeadlineResponse({
    required this.deadline,
    required this.isUrgent,
    required this.daysLeft,
  });
}