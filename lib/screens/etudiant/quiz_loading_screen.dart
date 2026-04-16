import 'package:flutter/material.dart';
import '../../services/quiz_service.dart';
import 'quiz_screen.dart';

class QuizLoadingScreen extends StatefulWidget {
  final int          matiereId;
  final String       matiereNom;
  final List<String> selectedFilenames;
  final bool         forceRegenerate;  // ← nouveau

  const QuizLoadingScreen({
    super.key,
    required this.matiereId,
    required this.matiereNom,
    required this.selectedFilenames,
    this.forceRegenerate = false,       // ← défaut false
  });

  @override
  State<QuizLoadingScreen> createState() => _QuizLoadingScreenState();
}

class _QuizLoadingScreenState extends State<QuizLoadingScreen> {

  @override
  void initState() {
    super.initState();
    _generateQuiz();
  }

  Future<void> _generateQuiz() async {
    try {
      // Si forceRegenerate → regénérer directement
      // Sinon → vérifier si les fichiers sont différents
      final response = widget.forceRegenerate
          ? await QuizService.regenerateQuiz(
        matiereId:         widget.matiereId,
        selectedFilenames: widget.selectedFilenames,
      )
          : await QuizService.getOrGenerateQuiz(  // ← utiliser getOrGenerateQuiz
        matiereId:         widget.matiereId,
        selectedFilenames: widget.selectedFilenames,
      );

      if (!mounted) return;

      if (response.questions.isEmpty) {
        throw Exception(
            'Le quiz généré ne contient aucune question. '
                'Vérifiez que des documents sont disponibles.');
      }

      // Afficher un message si quiz déjà existant
      if (!response.isNew && !widget.forceRegenerate) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Quiz existant chargé'),
            backgroundColor: Color(0xFF185FA5),
            duration: Duration(seconds: 2),
          ),
        );
      }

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
    return PopScope(
      canPop: false, // ← empêcher retour pendant chargement
      child: Scaffold(
        backgroundColor: const Color(0xFF1D9E75),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: Colors.white),
              const SizedBox(height: 24),
              Text(
                widget.forceRegenerate
                    ? 'Regénération du quiz...'
                    : 'Génération du quiz en cours...',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 12),
              Text(
                widget.matiereNom,
                style: const TextStyle(
                    color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 32),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  'L\'IA analyse vos cours et prépare vos questions.\n'
                      'Cela peut prendre 1 à 2 minutes.',
                  style: TextStyle(
                      color: Colors.white60,
                      fontSize: 12,
                      height: 1.6),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}