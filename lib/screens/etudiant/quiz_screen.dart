import 'package:flutter/material.dart';
import '../../models/quiz_generate_response.dart';
import 'score_screen.dart';

class QuizScreen extends StatefulWidget {
  final QuizGenerateResponse quizResponse;
  final int                  matiereId;

  const QuizScreen({
    super.key,
    required this.quizResponse,
    required this.matiereId,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int                    _currentIndex  = 0;
  String?                _selectedChoice;   // "A", "B", "C" ou "D"
  bool                   _answered      = false;
  int                    _score         = 0;
  final Map<int, String> _userAnswers   = {};

  QuizQuestionDTO get _current =>
      widget.quizResponse.questions[_currentIndex];

  bool get _isLast =>
      _currentIndex == widget.quizResponse.questions.length - 1;

  // ── Lettre forcée par position 0→A 1→B 2→C 3→D ───────────────
  // On ignore totalement ce que le LLM a mis comme préfixe
  String _letterOf(int positionIndex) {
    const letters = ['A', 'B', 'C', 'D'];
    if (positionIndex < letters.length) return letters[positionIndex];
    return '?';
  }

  // ── Texte affiché : on enlève TOUT préfixe lettre/chiffre+séparateur
  String _choiceText(String choice) {
    final stripped = choice
        .replaceFirst(RegExp(r'^[A-Za-z0-9][.):\-]\s*'), '')
        .trim();
    return stripped.isNotEmpty ? stripped : choice;
  }

  // ── Normaliser reponseCorrecte → toujours A/B/C/D ────────────
  String _normalizeCorrect(String raw) {
    final cleaned = raw.trim().toUpperCase().replaceAll(
        RegExp(r'[^A-D]'), '');
    return cleaned.isNotEmpty ? cleaned[0] : '';
  }

  // ── Tap sur un choix ──────────────────────────────────────────
  void _onChoiceTap(String letter) {
    if (_answered) return;
    final correct = _normalizeCorrect(_current.reponseCorrecte);
    setState(() {
      _selectedChoice         = letter;
      _answered               = true;
      if (letter == correct) _score++;
      _userAnswers[_currentIndex] = letter;
    });
  }

  // ── Question suivante / score final ───────────────────────────
  void _onNext() {
    if (_isLast) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ScoreScreen(
            templateId:  widget.quizResponse.templateId,
            matiereId:   widget.matiereId,
            matiereNom:  widget.quizResponse.matiereNom,
            score:       _score,
            total:       widget.quizResponse.questions.length,
            questions:   widget.quizResponse.questions,
            userAnswers: _userAnswers,
          ),
        ),
      );
    } else {
      setState(() {
        _currentIndex++;
        _selectedChoice = null;
        _answered       = false;
      });
    }
  }

  // ── Confirmation sortie ───────────────────────────────────────
  Future<void> _showExitConfirmation() async {
    final exit = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Quitter le quiz ?'),
        content: const Text('Votre progression sera perdue.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Continuer'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Quitter'),
          ),
        ],
      ),
    );
    if (exit == true && mounted) Navigator.of(context).pop();
  }

  // ── Helpers couleurs ──────────────────────────────────────────
  String get _correct => _normalizeCorrect(_current.reponseCorrecte);

  Color _bgColor(String letter) {
    if (!_answered) return Colors.white;
    if (letter == _correct)         return const Color(0xFFE1F5EE);
    if (letter == _selectedChoice)  return const Color(0xFFFCEBEB);
    return Colors.white;
  }

  Color _borderColor(String letter) {
    if (!_answered) return Colors.grey[300]!;
    if (letter == _correct)         return const Color(0xFF1D9E75);
    if (letter == _selectedChoice)  return const Color(0xFFE24B4A);
    return Colors.grey[200]!;
  }

  Color _circleColor(String letter) {
    if (!_answered)                 return const Color(0xFFF0F2F5);
    if (letter == _correct)         return const Color(0xFF1D9E75);
    if (letter == _selectedChoice)  return const Color(0xFFE24B4A);
    return const Color(0xFFF0F2F5);
  }

  Color _circleTextColor(String letter) {
    if (_answered &&
        (letter == _correct || letter == _selectedChoice)) {
      return Colors.white;
    }
    return const Color(0xFF1A1A2E);
  }

  Widget? _trailingIcon(String letter) {
    if (!_answered) return null;
    if (letter == _correct) {
      return const Icon(Icons.check_circle_rounded,
          color: Color(0xFF1D9E75));
    }
    if (letter == _selectedChoice) {
      return const Icon(Icons.cancel_rounded,
          color: Color(0xFFE24B4A));
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.quizResponse.questions.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F6FA),
        appBar: AppBar(
          backgroundColor: const Color(0xFF1D9E75),
          foregroundColor: Colors.white,
          title: const Text('Quiz'),
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline,
                  size: 52, color: Colors.red),
              const SizedBox(height: 16),
              const Text(
                'Aucune question disponible pour ce quiz.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1D9E75),
                    foregroundColor: Colors.white),
                child: const Text('Retour'),
              ),
            ],
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _showExitConfirmation();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F6FA),
        appBar: AppBar(
          backgroundColor: const Color(0xFF1D9E75),
          foregroundColor: Colors.white,
          automaticallyImplyLeading: false,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Quiz — ${widget.quizResponse.matiereNom}',
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.bold),
              ),
              Text(
                'Question ${_currentIndex + 1} / '
                    '${widget.quizResponse.questions.length}',
                style: const TextStyle(
                    fontSize: 11, color: Colors.white70),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.close_rounded),
              tooltip: 'Quitter',
              onPressed: _showExitConfirmation,
            ),
          ],
        ),
        body: Column(
          children: [

            // ── Barre de progression ──────────────────────
            LinearProgressIndicator(
              value: (_currentIndex + 1) /
                  widget.quizResponse.questions.length,
              color: const Color(0xFF1D9E75),
              backgroundColor: const Color(0xFFE1F5EE),
              minHeight: 5,
            ),

            // ── Contenu scrollable ────────────────────────
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // ── Card question ──────────────────────
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE1F5EE),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Question ${_currentIndex + 1}',
                              style: const TextStyle(
                                color: Color(0xFF1D9E75),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _current.statement,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1A2E),
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // ── Choix A B C D ──────────────────────
                    ..._current.choix.asMap().entries.map((entry) {
                      final idx    = entry.key;
                      final choice = entry.value;

                      // Lettre TOUJOURS par position → A B C D
                      final letter = _letterOf(idx);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: GestureDetector(
                          onTap: _answered
                              ? null
                              : () => _onChoiceTap(letter),
                          child: AnimatedContainer(
                            duration:
                            const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              color: _bgColor(letter),
                              borderRadius:
                              BorderRadius.circular(12),
                              border: Border.all(
                                color: _borderColor(letter),
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              children: [

                                // ── Cercle lettre A/B/C/D ──
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: _circleColor(letter),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      letter,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: _circleTextColor(
                                            letter),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),

                                // ── Texte sans le préfixe ──
                                Expanded(
                                  child: Text(
                                    _choiceText(choice),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Color(0xFF1A1A2E),
                                    ),
                                  ),
                                ),

                                if (_trailingIcon(letter) != null)
                                  _trailingIcon(letter)!,
                              ],
                            ),
                          ),
                        ),
                      );
                    }),

                    // ── Explication ───────────────────────
                    if (_answered &&
                        _current.explication.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE6F1FB),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            const Icon(
                                Icons.info_outline_rounded,
                                color: Colors.blue,
                                size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Explication : '
                                    '${_current.explication}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF1A1A2E),
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),

            // ── Bouton bas ────────────────────────────────
            Container(
              padding:
              const EdgeInsets.fromLTRB(16, 8, 16, 20),
              color: Colors.white,
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _answered ? _onNext : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1D9E75),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey[200],
                    padding: const EdgeInsets.symmetric(
                        vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: Text(
                    !_answered
                        ? 'Choisissez une réponse'
                        : _isLast
                        ? 'Voir mon score →'
                        : 'Question suivante →',
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}