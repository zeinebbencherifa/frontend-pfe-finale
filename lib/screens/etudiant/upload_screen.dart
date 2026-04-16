import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import '../../constants.dart';
import '../../core/storage.dart';
import '../../models/matiere.dart';

class UploadScreenEtudiant extends StatefulWidget {
  const UploadScreenEtudiant({super.key});

  @override
  State<UploadScreenEtudiant> createState() => _UploadScreenEtudiantState();
}

class _UploadScreenEtudiantState extends State<UploadScreenEtudiant> {
  // ── Matières ──────────────────────────────────────────────────
  List<Matiere> _matieres        = [];
  Matiere?      _selectedMatiere;
  bool          _loadingMatieres = true;
  String?       _erreurMatieres;

  // ── Fichier ───────────────────────────────────────────────────
  File?   _selectedFile;
  String? _selectedFileName;

  // ── Upload ────────────────────────────────────────────────────
  bool _isLoading = false;

  static const int _maxFileBytes = 10 * 1024 * 1024; // 10 MB

  @override
  void initState() {
    super.initState();
    _loadMatieres();
  }

  // ── ÉTAPE 1 : Charger les matières ────────────────────────────
  Future<void> _loadMatieres() async {
    setState(() {
      _loadingMatieres = true;
      _erreurMatieres  = null;
    });

    try {
      final filiereId = await AppStorage.getFiliereId();
      final token     = await AppStorage.getToken();

      print('[UPLOAD] filiereId = $filiereId');
      print('[UPLOAD] token = $token');

      if (filiereId == null || filiereId == 0) {
        if (mounted) {
          setState(() {
            _loadingMatieres = false;
            _erreurMatieres  =
                'Aucune filière assignée à votre compte.\nContactez un administrateur.';
          });
        }
        return;
      }

      final url = '$kBaseUrl/api/admin/filieres/$filiereId/matieres';
      print('[UPLOAD] url = $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type':  'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 30));

      print('[UPLOAD] status = ${response.statusCode}');
      print('[UPLOAD] body = ${response.body}');

      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        final matieres = list
            .map((e) => Matiere.fromJson(e as Map<String, dynamic>))
            .toList();

        if (mounted) {
          setState(() {
            _matieres        = matieres;
            _loadingMatieres = false;
          });
        }
      } else {
        throw Exception('Erreur ${response.statusCode}');
      }
    } catch (e) {
      print('[UPLOAD] erreur chargement matières : $e');
      if (mounted) {
        setState(() {
          _loadingMatieres = false;
          _erreurMatieres  = 'Impossible de charger les matières.';
        });
      }
    }
  }

  // ── ÉTAPE 2 : Sélectionner un fichier PDF ─────────────────────
  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (result == null || result.files.isEmpty) return;

    final picked = result.files.first;
    final file   = File(picked.path!);
    final size   = await file.length();

    if (size > _maxFileBytes) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Fichier trop volumineux (max. 10 Mo)'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    setState(() {
      _selectedFile     = file;
      _selectedFileName = picked.name;
    });
  }

  // ── ÉTAPE 3 : Uploader ────────────────────────────────────────
  Future<void> _upload() async {
    if (_selectedFile == null || _selectedMatiere == null) return;

    setState(() => _isLoading = true);

    try {
      final etudiantId = await AppStorage.getEtudiantId();
      final token      = await AppStorage.getToken();

      if (etudiantId == null || etudiantId == 0) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Session invalide. Reconnectez-vous.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final url = '$kBaseUrl/api/materials/upload/$etudiantId'
          '?matiereId=${_selectedMatiere!.id}';
      print('[UPLOAD] upload url = $url');

      final request = http.MultipartRequest('POST', Uri.parse(url));
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.files.add(
        await http.MultipartFile.fromPath('file', _selectedFile!.path),
      );

      final streamed  = await request.send().timeout(const Duration(seconds: 60));
      final response  = await http.Response.fromStream(streamed);

      print('[UPLOAD] upload status = ${response.statusCode}');
      print('[UPLOAD] upload body   = ${response.body}');

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Fichier uploadé avec succès !'),
            backgroundColor: kPrimary,
          ),
        );
        setState(() {
          _selectedFile     = null;
          _selectedFileName = null;
          _selectedMatiere  = null;
        });
      } else {
        String errMsg = 'Erreur lors de l\'upload (${response.statusCode})';
        try {
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          errMsg = data['message'] as String? ?? errMsg;
        } catch (_) {}
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errMsg), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      print('[UPLOAD] erreur upload : $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erreur réseau. Vérifiez votre connexion.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── UI ─────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        title: const Text('Importer un cours',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A2E),
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Dropdown Matière ──────────────────────────
            Container(
              height: 54,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2))
                ],
              ),
              child: _loadingMatieres
                  ? const Row(children: [
                      SizedBox(
                        width: 18, height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: kPrimary),
                      ),
                      SizedBox(width: 12),
                      Text('Chargement des matières…',
                          style: TextStyle(color: Colors.grey)),
                    ])
                  : _erreurMatieres != null
                      ? Row(children: [
                          const Icon(Icons.warning_amber_rounded,
                              color: Colors.orange, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(_erreurMatieres!,
                                style: const TextStyle(
                                    color: Colors.orange, fontSize: 12)),
                          ),
                          IconButton(
                            icon: const Icon(Icons.refresh_rounded,
                                color: kPrimary, size: 20),
                            onPressed: _loadMatieres,
                            tooltip: 'Réessayer',
                          ),
                        ])
                      : _matieres.isEmpty
                          ? Row(children: [
                              const Icon(Icons.info_outline_rounded,
                                  color: Colors.orange, size: 18),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Aucune matière trouvée pour votre filière',
                                  style: TextStyle(
                                      color: Colors.orange, fontSize: 12),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.refresh_rounded,
                                    color: kPrimary, size: 20),
                                onPressed: _loadMatieres,
                                tooltip: 'Réessayer',
                              ),
                            ])
                          : DropdownButton<Matiere>(
                              value: _selectedMatiere,
                              hint: const Text('Choisir une matière'),
                              isExpanded: true,
                              underline: const SizedBox(),
                              icon: const Icon(Icons.keyboard_arrow_down_rounded),
                              items: _matieres
                                  .map((m) => DropdownMenuItem(
                                        value: m,
                                        child: Text(m.nom),
                                      ))
                                  .toList(),
                              onChanged: (m) =>
                                  setState(() => _selectedMatiere = m),
                            ),
            ),
            const SizedBox(height: 16),

            // ── Zone sélection fichier ────────────────────
            GestureDetector(
              onTap: _isLoading ? null : _pickFile,
              child: Container(
                width: double.infinity,
                height: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _selectedFile != null
                        ? kPrimary
                        : const Color(0xFFE0E0E0),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 2))
                  ],
                ),
                child: _selectedFile == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 56, height: 56,
                            decoration: BoxDecoration(
                                color: kPrimary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(14)),
                            child: const Icon(Icons.picture_as_pdf_rounded,
                                color: kPrimary, size: 28),
                          ),
                          const SizedBox(height: 12),
                          const Text('Appuyer pour choisir un PDF',
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1A1A2E))),
                          const SizedBox(height: 4),
                          Text('Format PDF — max. 10 Mo',
                              style: TextStyle(
                                  fontSize: 12, color: Colors.grey[500])),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 56, height: 56,
                            decoration: BoxDecoration(
                                color: Colors.red[50],
                                borderRadius: BorderRadius.circular(14)),
                            child: const Icon(Icons.picture_as_pdf_rounded,
                                color: Colors.red, size: 28),
                          ),
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Text(
                              _selectedFileName ?? '',
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1A1A2E)),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text('Prêt à uploader',
                              style: TextStyle(
                                  fontSize: 12, color: Colors.grey[500])),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 16),

            // ── Info ──────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: kPrimary.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded,
                      color: kPrimary, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Format accepté : PDF (max. 10 Mo)',
                      style: TextStyle(
                          color: kPrimary.withOpacity(0.9), fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Bouton upload ─────────────────────────────
            if (_selectedFile != null && _selectedMatiere != null)
              SizedBox(
                width: double.infinity,
                height: 54,
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: kPrimary))
                    : ElevatedButton.icon(
                        onPressed: _upload,
                        icon: const Icon(Icons.cloud_upload_rounded,
                            color: Colors.white),
                        label: const Text('Uploader',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimary,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                      ),
              ),
          ],
        ),
      ),
    );
  }
}
