import 'package:flutter/material.dart';
import 'package:smartstudy/screens/etudiant/quiz_history_screen.dart';
import '../../constants.dart';
import '../../models/course_material.dart';
import '../../services/flashcard_service.dart';
import '../../services/upload_service.dart';
import 'flashcard_history_screen.dart';
import 'quiz_document_select_screen.dart';
import 'summary_history_screen.dart';

class FichiersScreen extends StatefulWidget {
  final String matiereNom;
  final String semestre;
  final List<CoursMaterial> fichiers;
  final int? matiereId;

  const FichiersScreen({
    super.key,
    required this.matiereNom,
    required this.semestre,
    required this.fichiers,
    this.matiereId,
  });

  @override
  State<FichiersScreen> createState() => _FichiersScreenState();
}

class _FichiersScreenState extends State<FichiersScreen> {
  late List<CoursMaterial> _fichiers;
  bool _hasFlashcards = false;

  @override
  void initState() {
    super.initState();
    _fichiers = List.of(widget.fichiers);
    if (widget.matiereId != null) {
      FlashcardService.hasFlashcards(widget.matiereId!).then((v) {
        if (mounted) setState(() => _hasFlashcards = v);
      });
    }
  }

  Future<void> _supprimerDocument(CoursMaterial doc) async {
    final nom = doc.title.isNotEmpty ? doc.title : 'Document ${doc.idSupport}';

    final confirme = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer le document'),
        content: Text('Supprimer "$nom" ? Cette action est irréversible.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirme != true || !mounted) return;

    final erreur = await UploadService.deleteDocument(doc.idSupport);

    if (!mounted) return;

    if (erreur == null) {
      setState(() => _fichiers.removeWhere((f) => f.idSupport == doc.idSupport));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Document supprimé')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $erreur')),
      );
    }
  }

  // ── Navigation Flashcards ─────────────────────────────────────────────────
  void _ouvrirFlashcards() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FlashcardHistoryScreen(
          matiereId:  widget.matiereId!,
          matiereNom: widget.matiereNom,
        ),
      ),
    ).then((_) {
      if (widget.matiereId != null && mounted) {
        FlashcardService.hasFlashcards(widget.matiereId!).then((v) {
          if (mounted) setState(() => _hasFlashcards = v);
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A2E),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: kPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.matiereNom,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Color(0xFF1A1A2E),
              ),
            ),
            if (widget.semestre.isNotEmpty)
              Text(
                widget.semestre,
                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
              ),
          ],
        ),
        actions: [
          if (widget.semestre.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: kPrimary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    widget.semestre,
                    style: const TextStyle(
                        color: kPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // ── Grille 3 boutons ──────────────────────────────────────────────
          if (widget.matiereId != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  // ── Quiz ────────────────────────────────────────────────
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.quiz_rounded,
                      label: 'Mes quiz',
                      color: const Color(0xFF1D9E75),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QuizHistoryScreen(
                            matiereId:  widget.matiereId!,
                            matiereNom: widget.matiereNom,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // ── Flashcards ───────────────────────────────────────────
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.style_rounded,
                      label: 'Flashcards',
                      color: const Color(0xFF185FA5),
                      onTap: _ouvrirFlashcards,
                    ),
                  ),
                  const SizedBox(width: 10),

                  // ── Résumés ──────────────────────────────────────────────
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.auto_stories_rounded,
                      label: 'Résumés',
                      color: const Color(0xFF7B3FC4),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SummaryHistoryScreen(
                            matiereId:  widget.matiereId!,
                            matiereNom: widget.matiereNom,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // ── Titre section fichiers ────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Row(
              children: [
                const Icon(Icons.folder_open_rounded,
                    size: 16, color: kPrimary),
                const SizedBox(width: 6),
                Text(
                  'Documents (${_fichiers.length})',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
              ],
            ),
          ),

          // ── Liste des fichiers ────────────────────────────────────────────
          Expanded(
            child: _fichiers.isEmpty
                ? const Center(
                    child: Text(
                      'Aucun fichier dans cette matière',
                      style: TextStyle(color: Colors.grey, fontSize: 15),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 4),
                    itemCount: _fichiers.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, indent: 60),
                    itemBuilder: (context, index) {
                      final doc = _fichiers[index];
                      final nom = doc.title.isNotEmpty
                          ? doc.title
                          : 'Document ${doc.idSupport}';
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 4),
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.red[50],
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.picture_as_pdf_rounded,
                              color: Colors.red, size: 24),
                        ),
                        title: Text(
                          nom,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w500),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          doc.type.isNotEmpty ? doc.type : 'PDF',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey[500]),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // ── Résumé IA ──────────────────
                            IconButton(
                              tooltip: 'Résumé IA',
                              icon: const Icon(Icons.auto_awesome_rounded,
                                  color: kPrimary, size: 22),
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => SummaryHistoryScreen(
                                    matiereId:  widget.matiereId!,
                                    matiereNom: widget.matiereNom,
                                  ),
                                ),
                              ),
                            ),
                            // ── Supprimer ──────────────────
                            IconButton(
                              tooltip: 'Supprimer',
                              icon: const Icon(Icons.delete_outline_rounded,
                                  color: Colors.red, size: 22),
                              onPressed: () => _supprimerDocument(doc),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Widget bouton d'action ────────────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  final IconData     icon;
  final String       label;
  final Color        color;
  final VoidCallback? onTap;
  final bool         enabled;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = enabled ? color : Colors.grey[400]!;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: enabled
              ? effectiveColor.withOpacity(0.1)
              : Colors.grey[100],
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: enabled
                ? effectiveColor.withOpacity(0.25)
                : Colors.grey[200]!,
            width: 1.2,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: effectiveColor, size: 26),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: effectiveColor,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
