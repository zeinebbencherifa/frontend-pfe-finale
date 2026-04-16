import 'package:flutter/material.dart';
import '../../models/quiz_generate_response.dart';
import '../../services/quiz_service.dart';
import 'quiz_screen.dart';

class ScoreScreen extends StatefulWidget {
  final int                   templateId;
  final int                   matiereId;
  final String                matiereNom;
  final int                   score;
  final int                   total;
  final List<QuizQuestionDTO> questions;
  final Map<int, String>      userAnswers;

  const ScoreScreen({
    super.key,
    required this.templateId,
    required this.matiereId,
    required this.matiereNom,
    required this.score,
    required this.total,
    required this.questions,
    required this.userAnswers,
  });

  @override
  State<ScoreScreen> createState() => _ScoreScreenState();
}

class _ScoreScreenState extends State<ScoreScreen> {
  double get _pct => widget.total > 0 ? widget.score / widget.total : 0;

  Color get _scoreColor {
    if (_pct >= 0.8) return const Color(0xFF1D9E75);
    if (_pct >= 0.5) return const Color(0xFFBA7517);
    return const Color(0xFFE24B4A);
  }

  String get _mention {
    if (_pct >= 0.8) return 'Excellent ! 🎉';
    if (_pct >= 0.5) return 'Bien joué ! 💪';
    return 'À revoir 📚';
  }

  @override
  void initState() {
    super.initState();
    _saveScore();
  }

  Future<void> _repasserQuiz() async {
    try {
      final response = await QuizService.getTemplate(widget.templateId);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => QuizScreen(
            quizResponse: response,
            matiereId:    widget.matiereId,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : ${e.toString().replaceAll('Exception: ', '')}')),
      );
    }
  }

  Future<void> _saveScore() async {
    try {
      final attemptId = await QuizService.submitQuiz(
        templateId:  widget.templateId,
        score:       widget.score,
        total:       widget.total,
        questions:   widget.questions,
        userAnswers: widget.userAnswers,
      );
      print('[ScoreScreen] attempt sauvegardée : $attemptId');
    } catch (e) {
      print('[ScoreScreen] ERREUR enregistrement : $e');
      // Ne pas bloquer l'affichage du score
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A2E),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text('Résultat du quiz',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // ── Card score ───────────────────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Cercle score
                        Container(
                          width: 110, height: 110,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _scoreColor.withOpacity(0.12),
                            border: Border.all(color: _scoreColor, width: 3),
                          ),
                          child: Center(
                            child: Text(
                              '${widget.score}/${widget.total}',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: _scoreColor,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _mention,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: _scoreColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.matiereNom,
                          style: TextStyle(
                              fontSize: 13, color: Colors.grey[500]),
                        ),
                        const SizedBox(height: 20),
                        // Barre de progression
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: _pct,
                            minHeight: 10,
                            color: _scoreColor,
                            backgroundColor: Colors.grey[200],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${(_pct * 100).round()} %',
                          style: TextStyle(
                            color: _scoreColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── Section détail ───────────────────────────
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Détail des réponses',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  ...List.generate(widget.questions.length, (i) {
                    final q       = widget.questions[i];
                    final given   = widget.userAnswers[i];
                    final correct = given == q.reponseCorrecte;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: correct
                              ? const Color(0xFF1D9E75).withOpacity(0.3)
                              : const Color(0xFFE24B4A).withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            correct
                                ? Icons.check_circle_rounded
                                : Icons.cancel_rounded,
                            color: correct
                                ? const Color(0xFF1D9E75)
                                : const Color(0xFFE24B4A),
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Q${i + 1}. ${q.statement}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF1A1A2E),
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Text('Ta réponse : ',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[500])),
                                    Text(
                                      given ?? '—',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: correct
                                            ? const Color(0xFF1D9E75)
                                            : const Color(0xFFE24B4A),
                                      ),
                                    ),
                                    if (!correct) ...[
                                      Text('   Bonne réponse : ',
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[500])),
                                      Text(q.reponseCorrecte,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF1D9E75),
                                          )),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),

                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),

          // ── Boutons bas ───────────────────────────────────────
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            color: Colors.white,
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _repasserQuiz,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Repasser le quiz'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1D9E75),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        Navigator.popUntil(context, (r) => r.isFirst),
                    icon: const Icon(Icons.home_rounded),
                    label: const Text('Retourner à l\'accueil'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1A1A2E),
                      side: const BorderSide(color: Color(0xFF1A1A2E)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
