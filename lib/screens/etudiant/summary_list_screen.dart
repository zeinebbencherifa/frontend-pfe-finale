import 'package:flutter/material.dart';
import '../../models/course_material.dart';
import '../../services/summary_service.dart';
import 'summary_detail_screen.dart';

/// Page "Mes résumés" — liste tous les résumés IA pour une matière.
/// Chaque item correspond à un document (CoursMaterial) de la matière.
class SummaryListScreen extends StatefulWidget {
  final int                 matiereId;
  final String              matiereNom;
  final List<CoursMaterial> fichiers;

  const SummaryListScreen({
    super.key,
    required this.matiereId,
    required this.matiereNom,
    required this.fichiers,
  });

  @override
  State<SummaryListScreen> createState() => _SummaryListScreenState();
}

class _SummaryListScreenState extends State<SummaryListScreen> {
  // Map idSupport → résumé déjà chargé (null = pas encore chargé)
  final Map<int, String?> _resumes = {};
  final Set<int>          _loading = {};

  @override
  void initState() {
    super.initState();
    // Pré-remplir avec les résumés déjà stockés dans le modèle
    for (final f in widget.fichiers) {
      if (f.summary.isNotEmpty) {
        _resumes[f.idSupport] = f.summary;
      }
    }
  }

  // ── Vérifie si résumé existant puis affiche popup ou génère ─────────────
  Future<void> _onGenererTapped(CoursMaterial doc) async {
    if (_loading.contains(doc.idSupport)) return;

    final resumeExistant = _resumes[doc.idSupport];

    // Si un résumé existe déjà → afficher la popup de confirmation
    if (resumeExistant != null && resumeExistant.isNotEmpty) {
      await _afficherPopupResume(doc, resumeExistant);
    } else {
      // Pas de résumé → générer directement
      await _genererResume(doc);
    }
  }

  // ── Popup : résumé déjà existant ────────────────────────────────────────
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
              // Icône
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: const Color(0xFF7B3FC4).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_stories_rounded,
                  color: Color(0xFF7B3FC4),
                  size: 30,
                ),
              ),
              const SizedBox(height: 16),

              // Titre
              const Text(
                'Résumé déjà disponible',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),

              // Message
              Text(
                'Un résumé existe déjà pour ce document. Voulez-vous le lire ou en générer un nouveau ?',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey[600],
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),

              // Aperçu du résumé existant
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF7B3FC4).withOpacity(0.05),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFF7B3FC4).withOpacity(0.15),
                  ),
                ),
                child: Text(
                  resumeExistant,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF3A3A5C),
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Boutons
              Row(
                children: [
                  // Lire le résumé existant
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.pop(ctx, _PopupAction.lire),
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: const Text(
                        'Lire',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF7B3FC4),
                        side: const BorderSide(color: Color(0xFF7B3FC4)),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Regénérer
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(ctx, _PopupAction.regenerer),
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                      label: const Text(
                        'Regénérer',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7B3FC4),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Annuler
              TextButton(
                onPressed: () => Navigator.pop(ctx, _PopupAction.annuler),
                child: Text(
                  'Annuler',
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted) return;

    switch (action) {
      case _PopupAction.lire:
        _ouvrirDetail(doc, resumeExistant);
        break;
      case _PopupAction.regenerer:
        await _genererResume(doc);
        break;
      case _PopupAction.annuler:
      case null:
        break;
    }
  }

  // ── Génère (ou regénère) le résumé via l'API ────────────────────────────
  Future<void> _genererResume(CoursMaterial doc) async {
    if (_loading.contains(doc.idSupport)) return;

    setState(() => _loading.add(doc.idSupport));

    try {
      final resume = await SummaryService.getOrGenerateSummary(doc.idSupport);
      if (mounted) {
        setState(() {
          _resumes[doc.idSupport] = resume;
          _loading.remove(doc.idSupport);
        });
        // Ouvrir directement le résumé généré
        _ouvrirDetail(doc, resume);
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

  // ── Ouvrir le détail d'un résumé ─────────────────────────────────────────
  void _ouvrirDetail(CoursMaterial doc, String resume) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SummaryDetailScreen(
          titre:   doc.title.isNotEmpty ? doc.title : 'Document ${doc.idSupport}',
          resume:  resume,
          coursId: doc.idSupport,
          onRefresh: () => _genererResume(doc),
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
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
      ),
      body: widget.fichiers.isEmpty
          ? _buildVide()
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: widget.fichiers.length,
        itemBuilder: (context, index) {
          final doc       = widget.fichiers[index];
          final nom       = doc.title.isNotEmpty
              ? doc.title
              : 'Document ${doc.idSupport}';
          final resume    = _resumes[doc.idSupport];
          final isLoading = _loading.contains(doc.idSupport);

          return _SummaryCard(
            nom:       nom,
            resume:    resume,
            isLoading: isLoading,
            onGenerer: () => _onGenererTapped(doc),
            onOuvrir:  resume != null
                ? () => _ouvrirDetail(doc, resume)
                : null,
          );
        },
      ),
    );
  }

  Widget _buildVide() {
    return Center(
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
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E))),
          const SizedBox(height: 8),
          Text(
            'Importez des cours pour générer des résumés IA.',
            style: TextStyle(fontSize: 13, color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── Enum actions popup ────────────────────────────────────────────────────────

enum _PopupAction { lire, regenerer, annuler }

// ── Card résumé par document ──────────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  final String        nom;
  final String?       resume;
  final bool          isLoading;
  final VoidCallback  onGenerer;
  final VoidCallback? onOuvrir;

  const _SummaryCard({
    required this.nom,
    required this.resume,
    required this.isLoading,
    required this.onGenerer,
    this.onOuvrir,
  });

  @override
  Widget build(BuildContext context) {
    final hasResume = resume != null && resume!.isNotEmpty;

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

            // ── En-tête ───────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.picture_as_pdf_rounded,
                      color: Colors.red, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nom,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1A1A2E)),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: hasResume
                              ? const Color(0xFF7B3FC4).withOpacity(0.1)
                              : Colors.grey[100],
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          hasResume ? 'Résumé disponible' : 'Non généré',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: hasResume
                                ? const Color(0xFF7B3FC4)
                                : Colors.grey[500],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // ── Aperçu du résumé ──────────────────────────
            if (hasResume) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF7B3FC4).withOpacity(0.05),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFF7B3FC4).withOpacity(0.12),
                  ),
                ),
                child: Text(
                  resume!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF3A3A5C),
                    height: 1.5,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 12),

            // ── Boutons ───────────────────────────────────
            Row(
              children: [
                // Voir le résumé complet
                if (hasResume)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onOuvrir,
                      icon: const Icon(Icons.open_in_new_rounded, size: 15),
                      label: const Text('Lire',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF7B3FC4),
                        side: const BorderSide(color: Color(0xFF7B3FC4)),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),

                if (hasResume) const SizedBox(width: 10),

                Expanded(
                  child: isLoading
                      ? Container(
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFF7B3FC4).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF7B3FC4),
                        ),
                      ),
                    ),
                  )
                      : ElevatedButton.icon(
                    onPressed: onGenerer,
                    icon: Icon(
                      hasResume
                          ? Icons.refresh_rounded
                          : Icons.auto_awesome_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                    label: Text(
                      hasResume ? 'Regénérer' : 'Générer',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7B3FC4),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}