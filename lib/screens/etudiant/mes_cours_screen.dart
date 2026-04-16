// lib/screens/etudiant/mes_cours_screen.dart

import 'package:flutter/material.dart';
import '../../constants.dart';
import '../../core/storage.dart';
import '../../models/course_material.dart';
import '../../services/cours_service.dart';
import 'fichiers_screen.dart';

class MesCoursScreen extends StatefulWidget {
  final VoidCallback? onGoToUpload;

  const MesCoursScreen({super.key, this.onGoToUpload});

  @override
  State<MesCoursScreen> createState() => _MesCoursScreenState();
}

class _MesCoursScreenState extends State<MesCoursScreen> {
  List<CoursMaterial> _cours = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCours();
  }

  // ── Chargement ────────────────────────────────────────────────
  Future<void> _loadCours() async {
    setState(() => _isLoading = true);
    try {
      final etudiantId = await AppStorage.getEtudiantId();

      if (etudiantId == null || etudiantId == 0) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Session invalide. Reconnectez-vous.'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      final cours = await CoursService.getMesCours(etudiantId);
      if (mounted) setState(() { _cours = cours; _isLoading = false; });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible de charger vos cours. Vérifiez votre connexion.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ── Groupement par matière ─────────────────────────────────────
  Map<String, List<CoursMaterial>> _groupParMatiere(List<CoursMaterial> cours) {
    final Map<String, List<CoursMaterial>> grouped = {};
    for (final c in cours) {
      final key = c.matiereNom ?? 'Sans matière';
      grouped.putIfAbsent(key, () => []).add(c);
    }
    return grouped;
  }

  // ── Navigation vers FichiersScreen ────────────────────────────
  void _ouvrirMatiere(
      String matiereNom, String semestre, List<CoursMaterial> fichiers) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FichiersScreen(
          matiereNom: matiereNom,
          semestre: semestre,
          fichiers: fichiers,
          matiereId: fichiers.isNotEmpty ? fichiers.first.matiereId : null,
        ),
      ),
    ).then((_) => _loadCours()); // refresh après retour
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        title: const Text('Mes cours',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A2E),
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : RefreshIndicator(
        color: kPrimary,
        onRefresh: _loadCours,
        child: _cours.isEmpty ? _buildVide() : _buildListe(),
      ),
    );
  }

  // ── État vide ──────────────────────────────────────────────────
  Widget _buildVide() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: SizedBox(
        height: MediaQuery.of(context).size.height - 180,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.folder_open_rounded, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              const Text(
                'Aucun cours importé',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E)),
              ),
              const SizedBox(height: 8),
              Text(
                'Importez vos premiers cours depuis l\'onglet Upload',
                style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: widget.onGoToUpload,
                icon: const Icon(Icons.upload_file_rounded, color: Colors.white),
                label: const Text('Importer un cours',
                    style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Liste des matières ─────────────────────────────────────────
  Widget _buildListe() {
    final grouped = _groupParMatiere(_cours);

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: grouped.length,
      itemBuilder: (context, index) {
        final matiereNom = grouped.keys.elementAt(index);
        final fichiers = grouped[matiereNom]!;
        final semestre = fichiers.first.semestre ?? '';
        final count = fichiers.length;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            color: Colors.white,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _ouvrirMatiere(matiereNom, semestre, fichiers),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    // ── Icône matière ──────────────────────
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: kPrimary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.menu_book_rounded,
                          color: kPrimary, size: 24),
                    ),
                    const SizedBox(width: 14),

                    // ── Infos matière ──────────────────────
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            matiereNom,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Color(0xFF1A1A2E)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$count fichier${count > 1 ? 's' : ''}',
                            style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                          ),
                        ],
                      ),
                    ),

                    // ── Badge semestre + flèche ────────────
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (semestre.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: kPrimary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              semestre,
                              style: const TextStyle(
                                  color: kPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11),
                            ),
                          ),
                        const SizedBox(height: 6),
                        Icon(Icons.arrow_forward_ios_rounded,
                            size: 14, color: Colors.grey[400]),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}