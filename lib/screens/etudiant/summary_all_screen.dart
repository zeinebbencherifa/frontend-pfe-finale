import 'package:flutter/material.dart';
import '../../models/summary_dto.dart';
import '../../services/summary_service.dart';
import 'summary_detail_screen.dart';

/// Page qui affiche TOUS les résumés générés par l'étudiant,
/// toutes matières confondues, style "Mes quiz".
class SummaryAllScreen extends StatefulWidget {
  const SummaryAllScreen({super.key});

  @override
  State<SummaryAllScreen> createState() => _SummaryAllScreenState();
}

class _SummaryAllScreenState extends State<SummaryAllScreen> {
  List<SummaryDto> _summaries = [];
  bool    _isLoading = true;
  String? _error;

  // Filtre par matière
  String? _selectedMatiere;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final list = await SummaryService.getAllSummaries();
      if (mounted) {
        setState(() {
          _summaries = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error     = e.toString().replaceAll('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  // ── Matières distinctes pour le filtre ────────────────────────────────────
  List<String> get _matieres {
    final set = <String>{};
    for (final s in _summaries) {
      if (s.matiereNom.isNotEmpty) set.add(s.matiereNom);
    }
    return set.toList()..sort();
  }

  List<SummaryDto> get _filtered {
    if (_selectedMatiere == null) return _summaries;
    return _summaries
        .where((s) => s.matiereNom == _selectedMatiere)
        .toList();
  }

  void _ouvrirDetail(SummaryDto s) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SummaryDetailScreen(
          titre:   s.title.isNotEmpty ? s.title : 'Document ${s.coursId}',
          resume:  s.resume,
          coursId: s.coursId,
          onRefresh: () async {
            await SummaryService.getOrGenerateSummary(s.coursId);
            await _load();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF7B3FC4),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mes résumés',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            Text('Tous les résumés générés',
                style: TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF7B3FC4)))
          : _error != null
              ? _buildError()
              : _summaries.isEmpty
                  ? _buildVide()
                  : RefreshIndicator(
                      color: const Color(0xFF7B3FC4),
                      onRefresh: _load,
                      child: _buildContenu(),
                    ),
    );
  }

  // ── Contenu principal ─────────────────────────────────────────────────────

  Widget _buildContenu() {
    final filtered = _filtered;

    return Column(
      children: [

        // ── Barre de filtre par matière ───────────────────────────────────
        if (_matieres.length > 1)
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    label:    'Tout',
                    selected: _selectedMatiere == null,
                    onTap:    () => setState(() => _selectedMatiere = null),
                  ),
                  ..._matieres.map((m) => _FilterChip(
                        label:    m,
                        selected: _selectedMatiere == m,
                        onTap:    () => setState(() => _selectedMatiere = m),
                      )),
                ],
              ),
            ),
          ),

        // ── Liste ─────────────────────────────────────────────────────────
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final s = filtered[index];
              return _SummaryCard(
                summary: s,
                onTap:   () => _ouvrirDetail(s),
              );
            },
          ),
        ),
      ],
    );
  }

  // ── État vide ─────────────────────────────────────────────────────────────

  Widget _buildVide() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: SizedBox(
        height: MediaQuery.of(context).size.height - 200,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFF7B3FC4).withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.auto_stories_rounded,
                    size: 52, color: Color(0xFF7B3FC4)),
              ),
              const SizedBox(height: 20),
              const Text('Aucun résumé généré',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A2E))),
              const SizedBox(height: 8),
              Text(
                'Générez des résumés depuis\nvos cours pour les voir ici.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey[500]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Erreur ────────────────────────────────────────────────────────────────

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 52),
            const SizedBox(height: 14),
            Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              label: const Text('Réessayer',
                  style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7B3FC4)),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Card résumé ───────────────────────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  final SummaryDto   summary;
  final VoidCallback onTap;

  const _SummaryCard({required this.summary, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final nom = summary.title.isNotEmpty
        ? summary.title
        : 'Document ${summary.coursId}';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Date + badge matière ────────────────────────────────────
            Row(
              children: [
                const Icon(Icons.calendar_today_rounded,
                    size: 13, color: Colors.grey),
                const SizedBox(width: 5),
                Text(
                  _today(),
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
                const Spacer(),
                if (summary.matiereNom.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF7B3FC4).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      summary.matiereNom,
                      style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF7B3FC4)),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 12),

            // ── Icône + nom + aperçu ────────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.picture_as_pdf_rounded,
                      color: Colors.red, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nom,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1A1A2E)),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      // Aperçu du résumé
                      Text(
                        summary.resume,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[500],
                            height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // ── Bouton lire ─────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onTap,
                icon: const Icon(Icons.open_in_new_rounded,
                    size: 16, color: Color(0xFF7B3FC4)),
                label: const Text(
                  'Lire le résumé',
                  style: TextStyle(
                      color: Color(0xFF7B3FC4),
                      fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF7B3FC4)),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _today() {
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')}/'
        '${now.month.toString().padLeft(2, '0')}/'
        '${now.year}';
  }
}

// ── Chip filtre ───────────────────────────────────────────────────────────────

class _FilterChip extends StatelessWidget {
  final String   label;
  final bool     selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF7B3FC4)
              : Colors.grey[100],
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : Colors.grey[600],
          ),
        ),
      ),
    );
  }
}
