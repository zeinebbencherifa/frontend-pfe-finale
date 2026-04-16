import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import '../constants.dart';
import 'storage.dart';

class UnauthorizedException implements Exception {
  const UnauthorizedException();
}

class NetworkException implements Exception {
  final String message;
  const NetworkException(this.message);
}

class ApiClient {
  static const Duration _defaultTimeout  = Duration(seconds: 30);
  static const Duration _longTimeout     = Duration(minutes: 3);
  static const Duration _uploadTimeout   = Duration(minutes: 2);

  static Future<Map<String, String>> _headers({bool multipart = false}) async {
    final token = await AppStorage.getToken();
    final headers = <String, String>{};
    if (!multipart) headers['Content-Type'] = 'application/json';
    if (token != null) headers['Authorization'] = 'Bearer $token';
    return headers;
  }

  static Future<void> _check401(
      http.Response response, {
        bool skipAuth = false,
      }) async {
    if (response.statusCode == 401 && !skipAuth) {
      await AppStorage.clear();
      throw const UnauthorizedException();
    }
  }

  static Exception _wrap(Object e) {
    if (e is SocketException || e is http.ClientException) {
      return const NetworkException('Impossible de joindre le serveur.');
    }
    if (e is Exception) return e;
    return Exception(e.toString());
  }

  // ── GET ────────────────────────────────────────────────────
  static Future<http.Response> get(
      String path, {
        Duration? timeout,
      }) async {
    try {
      print('[API] GET $kBaseUrl$path');
      final response = await http
          .get(Uri.parse('$kBaseUrl$path'), headers: await _headers())
          .timeout(timeout ?? _defaultTimeout);
      print('[API] GET status = ${response.statusCode}');
      await _check401(response);
      return response;
    } on UnauthorizedException {
      rethrow;
    } catch (e) {
      print('[API] GET error = $e');
      throw _wrap(e);
    }
  }

  // ── POST ───────────────────────────────────────────────────
  static Future<http.Response> post(
      String path,
      Map<String, dynamic> body, {
        bool skipAuth = false,
        Duration? timeout,
      }) async {
    try {
      print('[API] POST $kBaseUrl$path');
      print('[API] POST body = $body');
      final response = await http
          .post(
        Uri.parse('$kBaseUrl$path'),
        headers: await _headers(),
        body: jsonEncode(body),
      )
          .timeout(timeout ?? _defaultTimeout);
      print('[API] POST status   = ${response.statusCode}');
      print('[API] POST response = ${response.body}');
      await _check401(response, skipAuth: skipAuth);
      return response;
    } on UnauthorizedException {
      rethrow;
    } catch (e) {
      print('[API] POST error = $e');
      throw _wrap(e);
    }
  }

  // ── POST long (pour Ollama / génération IA) ────────────────
  // Utilise un IOClient avec idleTimeout désactivé pour éviter
  // que l'OS Android coupe la connexion TCP pendant la génération.
  static Future<http.Response> postLong(
      String path,
      Map<String, dynamic> body, {
        bool skipAuth = false,
      }) async {
    final dartClient = HttpClient()
      ..idleTimeout       = const Duration(minutes: 10)
      ..connectionTimeout = const Duration(minutes: 10);
    final client = IOClient(dartClient);
    try {
      final headers = await _headers();
      print('[API] POST $kBaseUrl$path');
      print('[API] POST body = $body');
      final response = await client
          .post(
            Uri.parse('$kBaseUrl$path'),
            headers: headers,
            body: jsonEncode(body),
          )
          .timeout(_longTimeout);
      print('[API] POST status   = ${response.statusCode}');
      print('[API] POST response = ${response.body}');
      await _check401(response, skipAuth: skipAuth);
      return response;
    } on UnauthorizedException {
      rethrow;
    } catch (e) {
      print('[API] POST error = $e');
      throw _wrap(e);
    } finally {
      client.close();
    }
  }

  // ── PUT ────────────────────────────────────────────────────
  static Future<http.Response> put(
      String path,
      Map<String, dynamic> body, {
        Duration? timeout,
      }) async {
    try {
      print('[API] PUT $kBaseUrl$path');
      final response = await http
          .put(
        Uri.parse('$kBaseUrl$path'),
        headers: await _headers(),
        body: jsonEncode(body),
      )
          .timeout(timeout ?? _defaultTimeout);
      print('[API] PUT status = ${response.statusCode}');
      await _check401(response);
      return response;
    } on UnauthorizedException {
      rethrow;
    } catch (e) {
      print('[API] PUT error = $e');
      throw _wrap(e);
    }
  }

  // ── DELETE ─────────────────────────────────────────────────
  static Future<http.Response> delete(
      String path, {
        Duration? timeout,
      }) async {
    try {
      print('[API] DELETE $kBaseUrl$path');
      final response = await http
          .delete(Uri.parse('$kBaseUrl$path'), headers: await _headers())
          .timeout(timeout ?? _defaultTimeout);
      print('[API] DELETE status = ${response.statusCode}');
      await _check401(response);
      return response;
    } on UnauthorizedException {
      rethrow;
    } catch (e) {
      print('[API] DELETE error = $e');
      throw _wrap(e);
    }
  }

  // ── POST multipart (upload fichier) ───────────────────────
  static Future<http.Response> postMultipart(
      String path,
      File file,
      Map<String, String> fields,
      ) async {
    try {
      print('[API] MULTIPART POST $kBaseUrl$path');
      final token = await AppStorage.getToken();
      final request =
      http.MultipartRequest('POST', Uri.parse('$kBaseUrl$path'));
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.fields.addAll(fields);
      request.files.add(
          await http.MultipartFile.fromPath('file', file.path));

      final streamed = await request.send().timeout(_uploadTimeout);
      final response = await http.Response.fromStream(streamed);
      print('[API] MULTIPART status = ${response.statusCode}');
      await _check401(response);
      return response;
    } on UnauthorizedException {
      rethrow;
    } catch (e) {
      print('[API] MULTIPART error = $e');
      throw _wrap(e);
    }
  }
}