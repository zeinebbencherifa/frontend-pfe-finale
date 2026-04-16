import 'package:flutter/material.dart';
import '../../services/flashcard_service.dart';
import 'flashcard_review_screen.dart';

class FlashcardLoadingScreen extends StatefulWidget {
  final int          matiereId;
  final String       matiereNom;
  final List<String> selectedFilenames;
  final bool         forceRegenerate;

  const FlashcardLoadingScreen({
    super.key,
    required this.matiereId,
    required this.matiereNom,
    required this.selectedFilenames,
    this.forceRegenerate = false,
  });

  @override
  State<FlashcardLoadingScreen> createState() => _FlashcardLoadingScreenState();
}

class _FlashcardLoadingScreenState extends State<FlashcardLoadingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _dotController;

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
      final result = widget.forceRegenerate
          ? await FlashcardService.regenerate(
              matiereId:         widget.matiereId,
              selectedFilenames: widget.selectedFilenames,
            )
          : await FlashcardService.getOrGenerate(
              matiereId:         widget.matiereId,
              selectedFilenames: widget.selectedFilenames,
            );

      if (result.flashcards.isEmpty) {
        throw Exception('Aucune flashcard générée. Réessayez.');
      }

      if (!mounted) return;

      // Afficher un message si flashcards déjà existantes
      if (!result.isNew && !widget.forceRegenerate) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Flashcards existantes chargées'),
            backgroundColor: Color(0xFF185FA5),
            duration: Duration(seconds: 2),
          ),
        );
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => FlashcardReviewScreen(
            response:   result,
            matiereNom: widget.matiereNom,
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
                  // Icône flashcard
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE1F5EE),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(Icons.style_rounded,
                        color: Color(0xFF1D9E75), size: 52),
                  ),
                  const SizedBox(height: 32),

                  Text(
                    widget.forceRegenerate
                        ? 'Regénération des flashcards...'
                        : 'Génération des flashcards...',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A2E),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),

                  Text(
                    widget.matiereNom,
                    style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF1D9E75),
                        fontWeight: FontWeight.w500),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 36),

                  const SizedBox(
                    width: 48,
                    height: 48,
                    child: CircularProgressIndicator(
                      color: Color(0xFF1D9E75),
                      strokeWidth: 3.5,
                    ),
                  ),
                  const SizedBox(height: 32),

                  AnimatedBuilder(
                    animation: _dotController,
                    builder: (_, __) {
                      final dots =
                          '.' * ((_dotController.value * 4).toInt() % 4);
                      return Text(
                        "L'IA analyse vos cours et crée\nvos flashcards$dots",
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                          height: 1.5,
                        ),
                        textAlign: TextAlign.center,
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Cela peut prendre 1 à 2 minutes.',
                    style: TextStyle(fontSize: 12, color: Colors.grey[400]),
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
