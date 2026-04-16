import 'dart:math';
import 'package:flutter/material.dart';
import '../../models/flashcard_dto.dart';

class FlashcardReviewScreen extends StatefulWidget {
  final FlashcardResponse response;
  final String            matiereNom;

  const FlashcardReviewScreen({
    super.key,
    required this.response,
    required this.matiereNom,
  });

  @override
  State<FlashcardReviewScreen> createState() => _FlashcardReviewScreenState();
}

class _FlashcardReviewScreenState extends State<FlashcardReviewScreen> {
  int  _currentIndex = 0;
  bool _isFlipped    = false;

  List<FlashcardItem> get _cards => widget.response.flashcards;
  int                 get _total => _cards.length;

  void _flipCard() {
    setState(() => _isFlipped = !_isFlipped);
  }

  void _nextCard() {
    if (_currentIndex == _total - 1) {
      _showFinDialog();
    } else {
      setState(() {
        _currentIndex++;
        _isFlipped = false;
      });
    }
  }

  void _prevCard() {
    if (_currentIndex > 0) {
      setState(() {
        _currentIndex--;
        _isFlipped = false;
      });
    }
  }

  void _recommencer() {
    setState(() {
      _currentIndex = 0;
      _isFlipped    = false;
    });
  }

  void _showFinDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.celebration_rounded,
                color: Color(0xFF1D9E75), size: 28),
            SizedBox(width: 10),
            Text('Révision terminée !'),
          ],
        ),
        content: Text(
          'Vous avez parcouru $_total flashcard${_total > 1 ? 's' : ''}.',
          style: const TextStyle(fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _recommencer();
            },
            child: const Text('Recommencer',
                style: TextStyle(color: Color(0xFF1D9E75))),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1D9E75),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Retour aux matières',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_cards.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text('Révision · ${widget.matiereNom}')),
        body: const Center(child: Text('Aucune flashcard disponible.')),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A2E),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Color(0xFF1D9E75)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Révision · ${widget.matiereNom}',
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Color(0xFF1A1A2E)),
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              'Carte ${_currentIndex + 1} / $_total',
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // ── Barre de progression ──────────────────────
          LinearProgressIndicator(
            value: (_currentIndex + 1) / _total,
            backgroundColor: const Color(0xFFE1F5EE),
            valueColor:
                const AlwaysStoppedAnimation<Color>(Color(0xFF1D9E75)),
            minHeight: 4,
          ),

          const SizedBox(height: 16),

          // ── Points de progression ─────────────────────
          _buildProgressDots(),

          const SizedBox(height: 20),

          // ── Carte centrale ────────────────────────────
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GestureDetector(
                onTap: _flipCard,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: _isFlipped ? 1 : 0),
                  duration: const Duration(milliseconds: 400),
                  builder: (context, value, _) {
                    final angle = value * pi;
                    return Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.001)
                        ..rotateY(angle),
                      child: angle < pi / 2
                          ? _buildRecto()
                          : Transform(
                              alignment: Alignment.center,
                              transform:
                                  Matrix4.identity()..rotateY(pi),
                              child: _buildVerso(),
                            ),
                    );
                  },
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // ── Boutons navigation ────────────────────────
          _buildNavigationButtons(),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildProgressDots() {
    const maxDots = 10;
    final showDots = _total <= maxDots;

    if (!showDots) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (_currentIndex + 1) / _total,
            backgroundColor: Colors.grey[200],
            valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF1D9E75)),
            minHeight: 8,
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_total, (i) {
        Color color;
        double size;
        if (i == _currentIndex) {
          color = const Color(0xFF1D9E75);
          size  = 10;
        } else if (i < _currentIndex) {
          color = const Color(0xFFB2DFDB);
          size  = 8;
        } else {
          color = Colors.grey[300]!;
          size  = 8;
        }
        return Container(
          width: size,
          height: size,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        );
      }),
    );
  }

  Widget _buildRecto() {
    final card = _cards[_currentIndex];
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF1D9E75),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1D9E75).withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'QUESTION',
              style: TextStyle(
                  fontSize: 11,
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5),
            ),
            const SizedBox(height: 24),
            Text(
              card.question,
              style: const TextStyle(
                  fontSize: 15,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  height: 1.5),
              textAlign: TextAlign.center,
            ),
            const Spacer(),
            const Text(
              'Appuyez pour voir la réponse',
              style: TextStyle(
                  fontSize: 12,
                  color: Colors.white60),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerso() {
    final card = _cards[_currentIndex];
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF1D9E75), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'RÉPONSE',
              style: TextStyle(
                  fontSize: 11,
                  color: Color(0xFF1D9E75),
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5),
            ),
            const SizedBox(height: 24),
            Text(
              card.reponse,
              style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF1A1A2E),
                  height: 1.5),
              textAlign: TextAlign.center,
            ),
            const Spacer(),
            const Text(
              'Appuyez pour retourner',
              style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF1D9E75)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavigationButtons() {
    final isLast = _currentIndex == _total - 1;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          // Précédente
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _currentIndex == 0 ? null : _prevCard,
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 14),
              label: const Text('Précédente'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.grey[600],
                side: BorderSide(color: Colors.grey[300]!),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Suivante / Terminer
          Expanded(
            child: ElevatedButton.icon(
              onPressed: isLast ? _showFinDialog : _nextCard,
              icon: isLast
                  ? const Icon(Icons.check_circle_outline_rounded,
                      color: Colors.white, size: 18)
                  : const Icon(Icons.arrow_forward_ios_rounded,
                      color: Colors.white, size: 14),
              label: Text(
                isLast ? 'Terminer ✓' : 'Suivante',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1D9E75),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
