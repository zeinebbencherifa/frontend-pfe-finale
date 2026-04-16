import 'dart:convert';
import '../core/api_client.dart';

class ChatService {
  /// Envoie une question au chatbot RAG et retourne la réponse.
  static Future<String> ask(String question) => sendMessage(question);

  static Future<String> sendMessage(String question) async {
    try {
      final response = await ApiClient.postLong(
        '/api/chat/ask',
        {'question': question},
      );

      print('[ChatService] status = ${response.statusCode}');
      print('[ChatService] body   = ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['response'] as String? ?? 'Pas de réponse';
      }

      if (response.statusCode == 401) {
        throw Exception('Session expirée. Reconnectez-vous.');
      }

      throw Exception('Erreur serveur (${response.statusCode})');
    } on NetworkException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      rethrow;
    }
  }
}
