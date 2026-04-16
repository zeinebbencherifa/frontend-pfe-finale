import 'package:flutter/material.dart';
import '../../models/quiz_historique.dart';
import '../../services/quiz_service.dart';
import 'quiz_document_select_screen.dart';
import 'quiz_screen.dart';

class QuizHistoryScreen extends StatefulWidget {
  final int    matiereId;
  final String matiereNom;

  const QuizHistoryScreen({
    super.key,
    required this.matiereId,
    required this.matiereNom,
  });

  @override
  State<QuizHistoryScreen> createState() => _QuizHistoryScreenState();
}

class _QuizHistoryScreenState extends State<QuizHistoryScreen> {
  List<QuizHistorique> _historique = [];
  bool                 _isLoading  = true;
  String?              _error;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final all = await QuizService.getHistorique();

      // Garder uniquement les tentatives de cette matière
      final filtered = all
          .where((h) => h.matiereId == widget.matiereId)
          .toList();

      if (mounted) {
        setState(() {
          _historique = filtered;
          _isLoading  = false;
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

  /// Repasser un quiz — fonctionne qu'il soit actif ou archivé
  Future<void> _repasser(QuizHistorique h) async {
    if (h.templateId == null || !h.canRetake) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ce quiz n\'est plus disponible.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      // getTemplate fonctionne pour les templates actifs ET archivés
      final response = await QuizService.getTemplate(h.templateId!);
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => QuizScreen(
            quizResponse: response,
            matiereId:    widget.matiereId,
          ),
        ),
      );
      _loadHistory();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.red,
        ));
      }
    }
  }

  void _genererNouveau() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuizDocumentSelectScreen(
          matiereId:  widget.matiereId,
          matiereNom: widget.matiereNom,
        ),
      ),
    ).then((_) => _loadHistory());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1D9E75),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mes quiz',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold)),
            Text(widget.matiereNom,
                style: const TextStyle(
                    fontSize: 11,
                    color: Colors.white70),
                overflow: TextOverflow.ellipsis),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadHistory,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _genererNouveau,
        backgroundColor: const Color(0xFF1D9E75),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nouveau quiz',
            style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: _isLoading
          ? const Center(
          child: CircularProgressIndicator(
              color: Color(0xFF1D9E75)))
          : _error != null
          ? _buildError()
          : RefreshIndicator(
        color: const Color(0xFF1D9E75),
        onRefresh: _loadHistory,
        child: _historique.isEmpty
            ? _buildVide()
            : _buildListe(),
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
            const Icon(Icons.error_outline,
                color: Colors.red, size: 52),
            const SizedBox(height: 14),
            Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.red, fontSize: 14)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadHistory,
              icon: const Icon(Icons.refresh_rounded,
                  color: Colors.white),
              label: const Text('Réessayer',
                  style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1D9E75)),
            ),
          ],
        ),
      ),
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
                decoration: const BoxDecoration(
                  color: Color(0xFFE1F5EE),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.quiz_rounded,
                    size: 52, color: Color(0xFF1D9E75)),
              ),
              const SizedBox(height: 20),
              const Text('Aucun quiz effectué',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A2E))),
              const SizedBox(height: 8),
              Text(
                'Générez votre premier quiz\npour cette matière.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 13, color: Colors.grey[500]),
              ),
              const SizedBox(height: 28),
              ElevatedButton.icon(
                onPressed: _genererNouveau,
                icon: const Icon(Icons.add_rounded,
                    color: Colors.white),
                label: const Text('Générer un quiz',
                    style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1D9E75),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 28, vertical: 13),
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

  Widget _buildListe() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: _historique.length,
      itemBuilder: (context, index) {
        final h = _historique[index];
        return _AttemptCard(
          historique: h,
          onRepasser: () => _repasser(h),
        );
      },
    );
  }
}

// ── Card tentative ────────────────────────────────────────────────────────────

class _AttemptCard extends StatelessWidget {
  final QuizHistorique historique;
  final VoidCallback   onRepasser;

  const _AttemptCard({
    required this.historique,
    required this.onRepasser,
  });

  Color get _scoreColor {
    final pct = historique.pourcentage;
    if (pct >= 75) return const Color(0xFF1D9E75);
    if (pct >= 50) return const Color(0xFFFF9800);
    return const Color(0xFFE53935);
  }

  String get _mention {
    final pct = historique.pourcentage;
    if (pct >= 75) return 'Excellent';
    if (pct >= 50) return 'Passable';
    return 'À revoir';
  }

  String get _dateLabel {
    final d = historique.passedAt;
    // passedAt est une String ISO → on parse pour formater
    try {
      final dt = DateTime.parse(d);
      return '${dt.day.toString().padLeft(2, '0')}/'
          '${dt.month.toString().padLeft(2, '0')}/'
          '${dt.year}';
    } catch (_) {
      return d;
    }
  }

  /// true si le template a été remplacé par un nouveau quiz
  bool get _isArchived =>
      historique.templateId != null && !historique.canRetake
          ? true
          : historique.templateId == null;

  @override
  Widget build(BuildContext context) {
    // canRetake vient du backend : true = questions toujours dispo
    final bool canRetake = historique.canRetake &&
        historique.templateId != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── En-tête : date + badge archivé + mention ──
            Row(
              children: [
                const Icon(Icons.calendar_today_rounded,
                    size: 14, color: Colors.grey),
                const SizedBox(width: 6),
                Text(_dateLabel,
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[500],
                        fontWeight: FontWeight.w500)),

                // Badge "Archivé" si le quiz a été remplacé
                // mais les questions existent encore → on
                // affiche "Archivé" mais le bouton reste actif
                if (historique.templateId != null && canRetake &&
                    _isQuizReplaced(historique)) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('Archivé',
                        style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey[500])),
                  ),
                ],

                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: _scoreColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(_mention,
                      style: TextStyle(
                          color: _scoreColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 11)),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // ── Score + barre ─────────────────────────────
            Row(
              children: [
                _ScoreCircle(
                  score: historique.score,
                  total: historique.total,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${historique.pourcentage}% '
                            'de bonnes réponses',
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1A1A2E)),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: historique.pourcentage / 100,
                          minHeight: 8,
                          backgroundColor: Colors.grey[200],
                          valueColor:
                          AlwaysStoppedAnimation<Color>(
                              _scoreColor),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // ── Bouton repasser ───────────────────────────
            SizedBox(
              width: double.infinity,
              child: canRetake
                  ? OutlinedButton.icon(
                onPressed: onRepasser,
                icon: const Icon(
                    Icons.replay_rounded, size: 16),
                label: const Text(
                  'Repasser ce quiz',
                  style: TextStyle(
                      fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor:
                  const Color(0xFF1D9E75),
                  side: const BorderSide(
                      color: Color(0xFF1D9E75)),
                  shape: RoundedRectangleBorder(
                      borderRadius:
                      BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(
                      vertical: 10),
                ),
              )
                  : OutlinedButton.icon(
                onPressed: null,
                icon: const Icon(
                    Icons.lock_outline_rounded,
                    size: 16),
                label: const Text(
                  'Quiz non disponible',
                  style: TextStyle(
                      fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.grey,
                  side: BorderSide(
                      color: Colors.grey[300]!),
                  shape: RoundedRectangleBorder(
                      borderRadius:
                      BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(
                      vertical: 10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Détecte si ce quiz a été archivé (remplacé par un nouveau)
  /// en lisant le champ `archived` via `canRetake` et `templateId`
  bool _isQuizReplaced(QuizHistorique h) {
    // Le backend envoie canRetake=true même pour les archivés
    // car les questions sont conservées. On ne peut pas savoir
    // ici si c'est le quiz actif ou archivé sans champ dédié.
    // Pour afficher le badge "Archivé", il faudrait que le backend
    // envoie un champ `isArchived`. En attendant, on ne l'affiche pas.
    return false;
  }
}

// ── Cercle score ──────────────────────────────────────────────────────────────

class _ScoreCircle extends StatelessWidget {
  final int score;
  final int total;

  const _ScoreCircle({
    required this.score,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFE1F5EE),
        border: Border.all(
            color: const Color(0xFF1D9E75), width: 2.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('$score',
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1D9E75),
                  height: 1)),
          Text('/$total',
              style: const TextStyle(
                  fontSize: 10,
                  color: Colors.grey,
                  height: 1.2)),
        ],
      ),
    );
  }
}