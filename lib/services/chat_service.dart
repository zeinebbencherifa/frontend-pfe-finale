import 'dart:convert';
import '../core/api_client.dart';
import '../models/conversation.dart';
import '../models/message.dart';

class ChatService {

  // ── Envoyer un message ────────────────────────────────────────────────────

  static Future<String> ask(String question, {int? conversationId}) async {
    final body = <String, dynamic>{'question': question};
    if (conversationId != null) body['conversationId'] = conversationId;

    final response = await ApiClient.postLong('/api/chat/ask', body);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data['response'] as String? ?? '';
    }
    if (response.statusCode == 401) {
      throw Exception('Session expirée. Reconnectez-vous.');
    }
    throw Exception('Erreur serveur (${response.statusCode})');
  }

  // ── Lister les conversations ──────────────────────────────────────────────

  static Future<List<Conversation>> getConversations() async {
    try {
      final response = await ApiClient.get('/api/chat/conversations');
      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list
            .map((e) => Conversation.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  // ── Messages d'une conversation ───────────────────────────────────────────

  static Future<List<Message>> getMessages(int conversationId) async {
    try {
      final response = await ApiClient.get(
          '/api/chat/conversations/$conversationId/messages');
      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list
            .map((e) => Message.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  // ── Supprimer une conversation ────────────────────────────────────────────

  static Future<void> deleteConversation(int conversationId) async {
    try {
      await ApiClient.delete('/api/chat/conversations/$conversationId');
    } catch (_) {}
  }

  // ── Supprimer toutes les conversations ────────────────────────────────────

  static Future<void> deleteAll() async {
    try {
      await ApiClient.delete('/api/chat/conversations');
    } catch (_) {}
  }
}
