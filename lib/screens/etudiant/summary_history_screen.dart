import 'package:flutter/material.dart';
import '../../models/course_material.dart';
import '../../services/summary_service.dart';
import 'summary_detail_screen.dart';
import 'summary_loading_screen.dart';

class SummaryHistoryScreen extends StatefulWidget {
  final int    matiereId;
  final String matiereNom;

  const SummaryHistoryScreen({
    super.key,
    required this.matiereId,
    required this.matiereNom,
  });

  @override
  State<SummaryHistoryScreen> createState() => _SummaryHistoryScreenState();
}

class _SummaryHistoryScreenState extends State<SummaryHistoryScreen> {
  List<CoursMaterial> _fichiers  = [];
  Map<int, String?>   _resumes   = {};
  bool                _isLoading = true;
  String?             _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ── Charger fichiers + résumés ────────────────────────────────────────────

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final fichiers =
      await SummaryService.getFichiersByMatiere(widget.matiereId);

      final Map<int, String?> resumes = {};
      for (final f in fichiers) {
        if (f.summary.isNotEmpty && !f.summary.startsWith('❌')) {
          resumes[f.idSupport] = f.summary;
        } else {
          final saved = await SummaryService.getSavedSummary(f.idSupport);
          resumes[f.idSupport] = saved;
        }
      }

      if (mounted) {
        setState(() {
          _fichiers  = fichiers;
          _resumes   = resumes;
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

  // ── Ouvrir le résumé d'un document ────────────────────────────────────────

  void _ouvrirDetail(CoursMaterial doc) {
    final resume = _resumes[doc.idSupport];
    if (resume == null || resume.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SummaryDetailScreen(
          titre:    doc.title.isNotEmpty
              ? doc.title
              : 'Document ${doc.idSupport}',
          resume:   resume,
          coursId:  doc.idSupport,
          onRefresh: () async {
            final r = await SummaryService.getOrGenerateSummary(doc.idSupport);
            if (mounted) setState(() => _resumes[doc.idSupport] = r);
          },
        ),
      ),
    );
  }

  // ── Générer / regénérer un résumé ─────────────────────────────────────────

  void _generer(CoursMaterial doc) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SummaryLoadingScreen(
          matiereId:       widget.matiereId,
          matiereNom:      widget.matiereNom,
          fichiers:        [doc],
          forceRegenerate: true,
        ),
      ),
    ).then((_) => _load()); // rafraîchir à la fin
  }

  int get _nbResumes =>
      _resumes.values.where((v) => v != null && v.isNotEmpty).length;

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF7B3FC4),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mes résumés',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.bold)),
            Text(widget.matiereNom,
                style: const TextStyle(
                    fontSize: 11, color: Colors.white70),
                overflow: TextOverflow.ellipsis),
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
          : _fichiers.isEmpty
          ? _buildVide()
          : RefreshIndicator(
        color: const Color(0xFF7B3FC4),
        onRefresh: _load,
        child: _buildContenu(),
      ),
    );
  }

  // ── Contenu ───────────────────────────────────────────────────────────────

  Widget _buildContenu() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [

        // ── Card stats ────────────────────────────────────────────────────
        Container(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2)),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 54, height: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFF7B3FC4).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.auto_stories_rounded,
                    color: Color(0xFF7B3FC4), size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$_nbResumes résumé${_nbResumes > 1 ? 's' : ''} '
                          'généré${_nbResumes > 1 ? 's' : ''}',
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1A2E)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_fichiers.length} document'
                          '${_fichiers.length > 1 ? 's' : ''} dans cette matière',
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey[500]),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: _fichiers.isEmpty
                            ? 0
                            : _nbResumes / _fichiers.length,
                        minHeight: 7,
                        backgroundColor: Colors.grey[200],
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFF7B3FC4)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ── Label section ─────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text('Documents',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600])),
        ),

        // ── Cards documents ───────────────────────────────────────────────
        ..._fichiers.map((doc) {
          final nom       = doc.title.isNotEmpty
              ? doc.title
              : 'Document ${doc.idSupport}';
          final resume    = _resumes[doc.idSupport];
          final hasResume = resume != null && resume.isNotEmpty;

          return _SummaryDocCard(
            nom:       nom,
            hasResume: hasResume,
            onOuvrir:  hasResume ? () => _ouvrirDetail(doc) : null,
            onGenerer: () => _generer(doc),
          );
        }),
      ],
    );
  }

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
              const Text('Aucun document disponible',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A2E))),
              const SizedBox(height: 8),
              Text(
                'Importez des cours pour générer\ndes résumés IA.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey[500]),
              ),
            ],
          ),
        ),
      ),
    );
  }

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
                style: const TextStyle(color: Colors.red, fontSize: 14)),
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

// ── Card par document ─────────────────────────────────────────────────────────

class _SummaryDocCard extends StatelessWidget {
  final String        nom;
  final bool          hasResume;
  final VoidCallback? onOuvrir;
  final VoidCallback  onGenerer;

  const _SummaryDocCard({
    required this.nom,
    required this.hasResume,
    required this.onGenerer,
    this.onOuvrir,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [

            // ── Icône PDF ──────────────────────────────────
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.picture_as_pdf_rounded,
                  color: Colors.red, size: 24),
            ),
            const SizedBox(width: 14),

            // ── Nom + statut ───────────────────────────────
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
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: hasResume
                          ? const Color(0xFF7B3FC4).withOpacity(0.1)
                          : Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      hasResume ? 'Résumé disponible' : 'Non généré',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: hasResume
                              ? const Color(0xFF7B3FC4)
                              : Colors.orange[700]),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),

            // ── Bouton(s) action ───────────────────────────
            if (hasResume) ...[
              _ActionBtn(
                icon: Icons.open_in_new_rounded,
                label: 'Lire',
                filled: true,
                onTap: onOuvrir!,
              ),
              const SizedBox(width: 8),
              _ActionBtn(
                icon: Icons.refresh_rounded,
                label: '',
                filled: false,
                onTap: onGenerer,
              ),
            ] else
              _ActionBtn(
                icon: Icons.auto_awesome_rounded,
                label: 'Générer',
                filled: true,
                onTap: onGenerer,
              ),
          ],
        ),
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData     icon;
  final String       label;
  final bool         filled;
  final VoidCallback onTap;

  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (filled) {
      return ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 15, color: Colors.white),
        label: label.isEmpty
            ? const SizedBox.shrink()
            : Text(label,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 12)),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF7B3FC4),
          padding: label.isEmpty
              ? const EdgeInsets.all(10)
              : const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
          elevation: 0,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      );
    }
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF7B3FC4),
        side: const BorderSide(color: Color(0xFF7B3FC4)),
        padding: const EdgeInsets.all(10),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10)),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Icon(icon, size: 15),
    );
  }
}