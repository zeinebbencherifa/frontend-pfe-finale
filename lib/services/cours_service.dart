import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants.dart';
import '../core/storage.dart';
import '../models/course_material.dart'; // CoursMaterial (unified model)

class CoursService {
  static Future<List<CoursMaterial>> getMesCours(int etudiantId) async {
    final token = await AppStorage.getToken();

    final response = await http.get(
      Uri.parse('$kBaseUrl/api/materials/etudiant/$etudiantId'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    ).timeout(const Duration(seconds: 30));

    print('[MES COURS] status    = ${response.statusCode}');
    print('[MES COURS] etudiantId = $etudiantId');
    print('[MES COURS] token null? ${token == null}');
    print('[MES COURS] url       = $kBaseUrl/api/materials/etudiant/$etudiantId');
    final preview = response.body.length > 500
        ? response.body.substring(0, 500)
        : response.body;
    print('[MES COURS] body      = $preview');

    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .map((e) => CoursMaterial.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Erreur chargement cours : ${response.statusCode}');
  }
}