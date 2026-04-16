import 'package:flutter/material.dart';
import '../../models/course_material.dart';
import '../../services/summary_service.dart';
import 'summary_detail_screen.dart';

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
  List<CoursMaterial> _fichiers   = [];
  Map<int, String?>   _resumes    = {};
  Set<int>            _loading    = {};
  bool                _isLoading  = true;
  String?             _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ── Charger les fichiers de la matière + résumés sauvegardés ─────────────

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final fichiers =
      await SummaryService.getFichiersByMatiere(widget.matiereId);

      // Vérifier les résumés déjà sauvegardés pour chaque fichier
      final Map<int, String?> resumes = {};
      for (final f in fichiers) {
        // Si le model a déjà le summary rempli, on l'utilise directement
        if (f.summary.isNotEmpty && !f.summary.startsWith('❌')) {
          resumes[f.idSupport] = f.summary;
        } else {
          // Sinon on tente de le récupérer depuis le backend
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

  // ── Vérifie résumé existant → popup ou génère directement ───────────────

  Future<void> _onGenererTapped(CoursMaterial doc) async {
    if (_loading.contains(doc.idSupport)) return;

    final resumeExistant = _resumes[doc.idSupport];

    // Si résumé déjà chargé → popup
    if (resumeExistant != null &&
        resumeExistant.isNotEmpty &&
        !resumeExistant.startsWith('❌')) {
      await _afficherPopupResume(doc, resumeExistant);
    } else {
      // Pas de résumé en mémoire → vérifier via l'API avant de générer
      try {
        final saved = await SummaryService.getSavedSummary(doc.idSupport);
        if (saved != null &&
            saved.isNotEmpty &&
            !saved.startsWith('❌')) {
          // Il existe un résumé en DB → mettre à jour et afficher popup
          if (mounted) setState(() => _resumes[doc.idSupport] = saved);
          await _afficherPopupResume(doc, saved);
        } else {
          await _genererResume(doc);
        }
      } catch (_) {
        await _genererResume(doc);
      }
    }
  }

  // ── Popup : résumé déjà existant ─────────────────────────────────────────

  Future<void> _afficherPopupResume(CoursMaterial doc, String resumeExistant) async {
    final action = await showDialog<_PopupAction>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: const Color(0xFF7B3FC4).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.auto_stories_rounded,
                    color: Color(0xFF7B3FC4), size: 30),
              ),
              const SizedBox(height: 16),
              const Text(
                'Résumé déjà disponible',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Un résumé existe déjà pour ce document. Voulez-vous le lire ou en générer un nouveau ?',
                style: TextStyle(fontSize: 13, color: Colors.grey[600], height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              // Aperçu
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF7B3FC4).withOpacity(0.05),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: const Color(0xFF7B3FC4).withOpacity(0.15)),
                ),
                child: Text(
                  resumeExistant,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 11, color: Color(0xFF3A3A5C), height: 1.4),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.pop(ctx, _PopupAction.lire),
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: const Text('Lire',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF7B3FC4),
                        side: const BorderSide(color: Color(0xFF7B3FC4)),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(ctx, _PopupAction.regenerer),
                      icon: const Icon(Icons.refresh_rounded,
                          color: Colors.white, size: 16),
                      label: const Text('Regénérer',
                          style: TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w600)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7B3FC4),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(ctx, _PopupAction.annuler),
                child: Text('Annuler',
                    style: TextStyle(color: Colors.grey[500], fontSize: 13)),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted) return;
    switch (action) {
      case _PopupAction.lire:
        _ouvrirDetail(doc);
        break;
      case _PopupAction.regenerer:
        await _genererResume(doc);
        break;
      case _PopupAction.annuler:
      case null:
        break;
    }
  }

  // ── Génère (ou regénère) le résumé via l'API ─────────────────────────────

  Future<void> _genererResume(CoursMaterial doc) async {
    if (_loading.contains(doc.idSupport)) return;
    setState(() => _loading.add(doc.idSupport));
    try {
      final resume =
      await SummaryService.getOrGenerateSummary(doc.idSupport);
      if (mounted) {
        setState(() {
          _resumes[doc.idSupport] = resume;
          _loading.remove(doc.idSupport);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading.remove(doc.idSupport));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.red,
        ));
      }
    }
  }

  // ── Ouvrir le détail ──────────────────────────────────────────────────────

  void _ouvrirDetail(CoursMaterial doc) {
    final resume = _resumes[doc.idSupport];
    if (resume == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SummaryDetailScreen(
          titre:     doc.title.isNotEmpty ? doc.title : 'Document ${doc.idSupport}',
          resume:    resume,
          coursId:   doc.idSupport,
          onRefresh: () => _genererResume(doc),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────

  int get _nbResumes => _resumes.values.where((v) => v != null).length;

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
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            Text(widget.matiereNom,
                style: const TextStyle(fontSize: 11, color: Colors.white70),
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

  // ── Contenu principal ─────────────────────────────────────────────────────

  Widget _buildContenu() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [

        // ── Card statistique globale ──────────────────────────────────────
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
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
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
                      '$_nbResumes résumé${_nbResumes > 1 ? 's' : ''} généré${_nbResumes > 1 ? 's' : ''}',
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1A2E)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_fichiers.length} document${_fichiers.length > 1 ? 's' : ''} dans cette matière',
                      style: TextStyle(fontSize: 12, color: Colors.grey[500]),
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

        // ── Titre section ─────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            'Documents',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.grey[600]),
          ),
        ),

        // ── Une card par document ─────────────────────────────────────────
        ..._fichiers.map((doc) {
          final nom       = doc.title.isNotEmpty
              ? doc.title
              : 'Document ${doc.idSupport}';
          final resume    = _resumes[doc.idSupport];
          final hasResume = resume != null && resume.isNotEmpty;
          final isLoading = _loading.contains(doc.idSupport);

          return _SummaryDocCard(
            nom:       nom,
            hasResume: hasResume,
            isLoading: isLoading,
            onGenerer: () => _onGenererTapped(doc),
            onOuvrir:  hasResume ? () => _ouvrirDetail(doc) : null,
          );
        }),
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

// ── Enum actions popup ────────────────────────────────────────────────────────

enum _PopupAction { lire, regenerer, annuler }

// ── Card par document ─────────────────────────────────────────────────────────

class _SummaryDocCard extends StatelessWidget {
  final String        nom;
  final bool          hasResume;
  final bool          isLoading;
  final VoidCallback  onGenerer;
  final VoidCallback? onOuvrir;

  const _SummaryDocCard({
    required this.nom,
    required this.hasResume,
    required this.isLoading,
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
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Date + badge ──────────────────────────────────────────────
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
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: hasResume
                        ? const Color(0xFF7B3FC4).withOpacity(0.1)
                        : Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    hasResume ? 'Disponible' : 'Non généré',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: hasResume
                          ? const Color(0xFF7B3FC4)
                          : Colors.orange[700],
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // ── Icône + nom doc + barre ───────────────────────────────────
            Row(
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
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: hasResume ? 1.0 : 0.0,
                          minHeight: 7,
                          backgroundColor: Colors.grey[200],
                          valueColor: AlwaysStoppedAnimation<Color>(
                            hasResume
                                ? const Color(0xFF7B3FC4)
                                : Colors.grey[300]!,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        hasResume
                            ? 'Résumé généré par IA'
                            : 'Cliquez sur Générer pour créer le résumé',
                        style: TextStyle(
                            fontSize: 11, color: Colors.grey[500]),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // ── Boutons ───────────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: isLoading
                  ? Container(
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFF7B3FC4).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Color(0xFF7B3FC4)),
                  ),
                ),
              )
                  : hasResume
                  ? Row(
                children: [
                  // Lire
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: onOuvrir,
                      icon: const Icon(Icons.open_in_new_rounded,
                          size: 16, color: Colors.white),
                      label: const Text('Lire le résumé',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7B3FC4),
                        padding: const EdgeInsets.symmetric(
                            vertical: 11),
                        shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(10)),
                        elevation: 0,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Regénérer
                  Expanded(
                    flex: 1,
                    child: OutlinedButton.icon(
                      onPressed: onGenerer,
                      icon: const Icon(Icons.refresh_rounded,
                          size: 16),
                      label: const Text('Regén.',
                          style: TextStyle(
                              fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF7B3FC4),
                        side: const BorderSide(
                            color: Color(0xFF7B3FC4)),
                        padding: const EdgeInsets.symmetric(
                            vertical: 11),
                        shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ],
              )
                  : ElevatedButton.icon(
                onPressed: onGenerer,
                icon: const Icon(Icons.auto_awesome_rounded,
                    size: 16, color: Colors.white),
                label: const Text('Générer le résumé',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7B3FC4),
                  padding:
                  const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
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