// lib/services/upload_service.dart

import 'dart:io';
import 'package:http/http.dart' as http;
import '../constants.dart';
import '../core/storage.dart';
import '../models/course_material.dart';
import 'dart:convert';

class UploadService {
  /// Upload un fichier (PDF ou image) pour un étudiant et une matière.
  /// Endpoint : POST /api/materials/upload/{etudiantId}?matiereId={matiereId}
  static Future<CoursMaterial> uploadDocument({
    required File file,
    required int etudiantId,
    required int matiereId,
  }) async {
    final token = await AppStorage.getToken();

    final uri = Uri.parse(
        '$kBaseUrl/api/materials/upload/$etudiantId?matiereId=$matiereId');

    final request = http.MultipartRequest('POST', uri);

    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.files.add(await http.MultipartFile.fromPath('file', file.path));

    final streamed = await request.send().timeout(const Duration(seconds: 60));
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode == 200) {
      return CoursMaterial.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw Exception('Erreur upload : ${response.body}');
  }

  /// Supprime un document par son id.
  /// Endpoint : DELETE /api/materials/{id}
  /// Retourne null si succès, sinon le message d'erreur.
  static Future<String?> deleteDocument(int idSupport) async {
    try {
      final token = await AppStorage.getToken();

      final response = await http.delete(
        Uri.parse('$kBaseUrl/api/materials/$idSupport'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) return null;
      return 'Erreur ${response.statusCode} : ${response.body}';
    } catch (e) {
      return e.toString();
    }
  }
}