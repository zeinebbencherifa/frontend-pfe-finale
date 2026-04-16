import 'package:flutter/material.dart';
import '../../../constants.dart';
import '../../../models/etudiant_stats.dart';
import '../../../models/filiere.dart';
import '../../../models/matiere.dart';
import '../../../services/admin_service.dart';
import '../widgets/stat_card.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  List<Filiere>              _filieres          = [];
  List<EtudiantStats>        _etudiants         = [];
  Map<int, List<Matiere>>    _matieresByFiliere = {};
  int  _nbMatieres = 0;
  bool _isLoading  = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final filieres  = await AdminService.getFilieres();
      final etudiants = await AdminService.getEtudiants();

      // Charger toutes les matières en parallèle
      int nbMatieres = 0;
      Map<int, List<Matiere>> matieresByFiliere = {};
      if (filieres.isNotEmpty) {
        final futures = filieres.map((f) => AdminService.getMatieres(f.id));
        final results = await Future.wait(futures);
        nbMatieres = results.fold(0, (sum, list) => sum + list.length);
        for (int i = 0; i < filieres.length; i++) {
          matieresByFiliere[filieres[i].id] = results[i];
        }
      }

      if (mounted) {
        setState(() {
          _filieres          = filieres;
          _etudiants         = etudiants;
          _matieresByFiliere = matieresByFiliere;
          _nbMatieres        = nbMatieres;
          _isLoading         = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur chargement : $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  int get _totalDocs =>
      _etudiants.fold(0, (sum, e) => sum + e.totalDocs);

  int _nbEtudiantsParFiliere(Filiere f) =>
      _etudiants.where((e) => e.filiere == f.nom).length;

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: kPrimary));
    }

    return RefreshIndicator(
      color: kPrimary,
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Titre ──────────────────────────────────────
            const Text(
              'Vue d\'ensemble',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A2E),
              ),
            ),
            const SizedBox(height: 16),

            // ── Grille 2×2 ─────────────────────────────────
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.1,
              children: [
                StatCard(
                  label: 'Filières',
                  value: '${_filieres.length}',
                  icon:  Icons.school_rounded,
                  color: kPrimary,
                ),
                StatCard(
                  label: 'Matières',
                  value: '$_nbMatieres',
                  icon:  Icons.book_rounded,
                  color: kSecondary,
                ),
                StatCard(
                  label: 'Étudiants',
                  value: '${_etudiants.length}',
                  icon:  Icons.people_rounded,
                  color: const Color(0xFFBA7517),
                ),
                StatCard(
                  label: 'Documents',
                  value: '$_totalDocs',
                  icon:  Icons.upload_file_rounded,
                  color: const Color(0xFF993C1D),
                ),
              ],
            ),
            const SizedBox(height: 28),

            // ── Derniers étudiants ─────────────────────────
            const Text(
              'Derniers étudiants',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A2E),
              ),
            ),
            const SizedBox(height: 12),

            if (_etudiants.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Aucun étudiant inscrit',
                      style: TextStyle(color: Colors.grey[500])),
                ),
              )
            else
              ...(_etudiants.take(5).map((e) => _EtudiantRow(etudiant: e))),

            const SizedBox(height: 28),

            // ── Filières & matières ────────────────────────
            const Text(
              'Filières & matières',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A2E),
              ),
            ),
            const SizedBox(height: 12),

            if (_filieres.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Aucune filière',
                      style: TextStyle(color: Colors.grey[500])),
                ),
              )
            else
              ...(_filieres.map((f) {
                final matieres = _matieresByFiliere[f.id] ?? [];
                final nbEtudiants = _nbEtudiantsParFiliere(f);
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // En-tête filière
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: kPrimary.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.school_rounded,
                                color: kPrimary, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              f.nom,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Color(0xFF1A1A2E),
                              ),
                            ),
                          ),
                          // Badge étudiants
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: kSecondary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$nbEtudiants étudiant${nbEtudiants > 1 ? 's' : ''}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: kSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Badge matières
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: kPrimary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${matieres.length} mat.',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: kPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),

                      if (matieres.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        const Divider(height: 1, thickness: 0.5),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: matieres.map((m) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5F6FA),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                    color: Colors.grey.withOpacity(0.2)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    m.nom,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF1A1A2E),
                                    ),
                                  ),
                                  if (m.semestre != null) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 5, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: kPrimary.withOpacity(0.12),
                                        borderRadius:
                                            BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        m.semestre!,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: kPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ] else ...[
                        const SizedBox(height: 10),
                        Text(
                          'Aucune matière ajoutée',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey[400]),
                        ),
                      ],
                    ],
                  ),
                );
              })),
          ],
        ),
      ),
    );
  }
}

// ── Ligne étudiant ─────────────────────────────────────────────
class _EtudiantRow extends StatelessWidget {
  final EtudiantStats etudiant;
  const _EtudiantRow({required this.etudiant});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Avatar initiales
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: kPrimary.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                etudiant.initiales,
                style: const TextStyle(
                  color: kPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  etudiant.nomComplet.isNotEmpty
                      ? etudiant.nomComplet
                      : etudiant.nom,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14),
                ),
                Text(
                  etudiant.filiere,
                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                ),
              ],
            ),
          ),
          // Badge docs
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: kPrimary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${etudiant.totalDocs} doc${etudiant.totalDocs > 1 ? 's' : ''}',
              style: const TextStyle(
                  color: kPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
