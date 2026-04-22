import 'package:flutter/material.dart';
import '../../models/course_material.dart';
import '../../services/summary_service.dart';
import 'summary_detail_screen.dart';
import 'summary_history_screen.dart';

class SummaryLoadingScreen extends StatefulWidget {
  final int                 matiereId;
  final String              matiereNom;
  final List<CoursMaterial> fichiers;
  final bool                forceRegenerate;

  const SummaryLoadingScreen({
    super.key,
    required this.matiereId,
    required this.matiereNom,
    required this.fichiers,
    this.forceRegenerate = false,
  });

  @override
  State<SummaryLoadingScreen> createState() => _SummaryLoadingScreenState();
}

class _SummaryLoadingScreenState extends State<SummaryLoadingScreen>
    with SingleTickerProviderStateMixin {

  late AnimationController _dotController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _dotController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    _startGeneration();
  }

  @override
  void dispose() {
    _dotController.dispose();
    super.dispose();
  }

  Future<void> _startGeneration() async {
    try {
      final Map<int, String> resumes = {};

      for (int i = 0; i < widget.fichiers.length; i++) {
        if (!mounted) return;
        setState(() => _currentIndex = i);

        final doc = widget.fichiers[i];

        // Si résumé déjà présent et pas forceRegenerate → le réutiliser
        if (!widget.forceRegenerate) {
          if (doc.summary.isNotEmpty && !doc.summary.startsWith('❌')) {
            resumes[doc.idSupport] = doc.summary;
            continue;
          }
          try {
            final saved = await SummaryService.getSavedSummary(doc.idSupport);
            if (saved != null && saved.isNotEmpty) {
              resumes[doc.idSupport] = saved;
              continue;
            }
          } catch (_) {}
        }

        // Générer
        final resume = await SummaryService.getOrGenerateSummary(doc.idSupport);
        resumes[doc.idSupport] = resume;
      }

      if (!mounted) return;

      if (widget.fichiers.length == 1) {
        // ── 1 fichier → directement SummaryDetailScreen ──────────────────
        final doc    = widget.fichiers.first;
        final resume = resumes[doc.idSupport] ?? '';
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => SummaryDetailScreen(
              titre:   doc.title.isNotEmpty
                  ? doc.title
                  : 'Document ${doc.idSupport}',
              resume:  resume,
              coursId: doc.idSupport,
              onRefresh: () async {
                await SummaryService.getOrGenerateSummary(doc.idSupport);
              },
            ),
          ),
        );
      } else {
        // ── Plusieurs fichiers → SummaryHistoryScreen ─────────────────────
        // On navigue vers l'historique qui affiche tous les résumés de la matière
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => SummaryHistoryScreen(
              matiereId:  widget.matiereId,
              matiereNom: widget.matiereNom,
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total   = widget.fichiers.length;
    final current = _currentIndex + 1;
    final nomDoc  = total > 0
        ? widget.fichiers[_currentIndex.clamp(0, total - 1)].title
        : '';

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [

                  // ── Icône ──────────────────────────────────────
                  Container(
                    width: 96, height: 96,
                    decoration: BoxDecoration(
                      color: const Color(0xFF7B3FC4).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(Icons.auto_stories_rounded,
                        color: Color(0xFF7B3FC4), size: 52),
                  ),
                  const SizedBox(height: 32),

                  // ── Titre ──────────────────────────────────────
                  Text(
                    widget.forceRegenerate
                        ? 'Regénération des résumés...'
                        : 'Génération des résumés...',
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A2E)),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.matiereNom,
                    style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF7B3FC4),
                        fontWeight: FontWeight.w500),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 36),

                  // ── Progress (multi-fichiers) ──────────────────
                  if (total > 1) ...[
                    Text(
                      '$current / $total documents',
                      style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[500],
                          fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: current / total,
                        minHeight: 6,
                        backgroundColor: Colors.grey[200],
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFF7B3FC4)),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ] else ...[
                    const SizedBox(
                      width: 48, height: 48,
                      child: CircularProgressIndicator(
                          color: Color(0xFF7B3FC4), strokeWidth: 3.5),
                    ),
                    const SizedBox(height: 32),
                  ],

                  // ── Message animé ──────────────────────────────
                  AnimatedBuilder(
                    animation: _dotController,
                    builder: (_, __) {
                      final dots =
                          '.' * ((_dotController.value * 4).toInt() % 4);
                      final docLabel = nomDoc.length > 30
                          ? '${nomDoc.substring(0, 30)}…'
                          : nomDoc;
                      final msg = total > 1
                          ? 'Résumé de "$docLabel"$dots'
                          : "L'IA analyse votre cours$dots";
                      return Text(
                        msg,
                        style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                            height: 1.5),
                        textAlign: TextAlign.center,
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Cela peut prendre quelques instants.',
                    style: TextStyle(
                        fontSize: 12, color: Colors.grey[400]),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}