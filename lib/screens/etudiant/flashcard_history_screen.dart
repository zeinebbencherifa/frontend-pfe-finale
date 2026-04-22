import 'package:flutter/material.dart';
import '../../models/flashcard_dto.dart';
import '../../services/flashcard_service.dart';
import 'flashcard_document_select_screen.dart';
import 'flashcard_review_screen.dart';

class FlashcardHistoryScreen extends StatefulWidget {
  final int    matiereId;
  final String matiereNom;

  const FlashcardHistoryScreen({
    super.key,
    required this.matiereId,
    required this.matiereNom,
  });

  @override
  State<FlashcardHistoryScreen> createState() => _FlashcardHistoryScreenState();
}

class _FlashcardHistoryScreenState extends State<FlashcardHistoryScreen> {
  FlashcardResponse? _flashcards;
  bool    _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final result =
      await FlashcardService.getMesFlashcards(widget.matiereId);
      if (mounted) {
        setState(() { _flashcards = result; _isLoading = false; });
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

  void _genererNouveau() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FlashcardDocumentSelectScreen(
          matiereId:  widget.matiereId,
          matiereNom: widget.matiereNom,
        ),
      ),
    ).then((_) => _load());
  }

  void _reviserFlashcards() {
    if (_flashcards == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FlashcardReviewScreen(
          response:   _flashcards!,
          matiereNom: widget.matiereNom,
        ),
      ),
    );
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
            const Text('Mes flashcards',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.bold)),
            Text(widget.matiereNom,
                style: const TextStyle(
                    fontSize: 11, color: Colors.white70),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _genererNouveau,
        backgroundColor: const Color(0xFF1D9E75),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nouveau',
            style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: _isLoading
          ? const Center(
          child: CircularProgressIndicator(
              color: Color(0xFF1D9E75)))
          : _error != null
          ? _buildError()
          : _flashcards == null || _flashcards!.flashcards.isEmpty
          ? _buildVide()
          : RefreshIndicator(
        color: const Color(0xFF1D9E75),
        onRefresh: _load,
        child: _buildContenu(),
      ),
    );
  }

  // ── Contenu principal ─────────────────────────────────────────────────────

  Widget _buildContenu() {
    final cards = _flashcards!.flashcards;
    final total = cards.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [

        // ── Card résumé du set ────────────────────────────────────────────
        Container(
          margin: const EdgeInsets.only(bottom: 16),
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
                // ── Date + badge ────────────────────────────
                Row(
                  children: [
                    const Icon(Icons.calendar_today_rounded,
                        size: 14, color: Colors.grey),
                    const SizedBox(width: 6),
                    Text(
                      _formatDate(),
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[500],
                          fontWeight: FontWeight.w500),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1D9E75).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$total carte${total > 1 ? 's' : ''}',
                        style: const TextStyle(
                            color: Color(0xFF1D9E75),
                            fontWeight: FontWeight.w700,
                            fontSize: 11),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // ── Cercle + info ───────────────────────────
                Row(
                  children: [
                    Container(
                      width: 58, height: 58,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFE1F5EE),
                        border: Border.all(
                            color: const Color(0xFF1D9E75),
                            width: 2.5),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$total',
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1D9E75),
                                height: 1),
                          ),
                          Text(
                            'carte${total > 1 ? 's' : ''}',
                            style: const TextStyle(
                                fontSize: 9,
                                color: Colors.grey,
                                height: 1.2),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _flashcards!.titre,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1A1A2E)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: const LinearProgressIndicator(
                              value: 1.0,
                              minHeight: 8,
                              backgroundColor: Color(0xFFE1F5EE),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                  Color(0xFF1D9E75)),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$total flashcard${total > 1 ? 's' : ''} à réviser',
                            style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[500]),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // ── Bouton réviser ──────────────────────────
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _reviserFlashcards,
                    icon: const Icon(Icons.play_arrow_rounded,
                        color: Colors.white, size: 18),
                    label: const Text(
                      'Réviser ces flashcards',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1D9E75),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding:
                      const EdgeInsets.symmetric(vertical: 12),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // ── Titre liste ───────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            'Toutes les flashcards',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.grey[600]),
          ),
        ),

        // ── Liste des flashcards ──────────────────────────────────────────
        ...cards.asMap().entries.map((entry) {
          final i    = entry.key;
          final card = entry.value;
          return _FlashcardItem(
            index:    i + 1,
            total:    total,
            question: card.question,
            reponse:  card.reponse,
          );
        }),
      ],
    );
  }

  String _formatDate() {
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')}/'
        '${now.month.toString().padLeft(2, '0')}/'
        '${now.year}';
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
                decoration: const BoxDecoration(
                  color: Color(0xFFE1F5EE),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.style_rounded,
                    size: 52, color: Color(0xFF1D9E75)),
              ),
              const SizedBox(height: 20),
              const Text('Aucune flashcard générée',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A2E))),
              const SizedBox(height: 8),
              Text(
                'Générez vos premières flashcards\npour cette matière.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey[500]),
              ),
              const SizedBox(height: 28),
              ElevatedButton.icon(
                onPressed: _genererNouveau,
                icon: const Icon(Icons.add_rounded,
                    color: Colors.white),
                label: const Text('Générer des flashcards',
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

  // ── Erreur ────────────────────────────────────────────────────────────────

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
              onPressed: _load,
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
}

// ── Item flashcard (accordéon) ────────────────────────────────────────────────

class _FlashcardItem extends StatefulWidget {
  final int    index;
  final int    total;
  final String question;
  final String reponse;

  const _FlashcardItem({
    required this.index,
    required this.total,
    required this.question,
    required this.reponse,
  });

  @override
  State<_FlashcardItem> createState() => _FlashcardItemState();
}

class _FlashcardItemState extends State<_FlashcardItem> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── En-tête ───────────────────────────────────────────────────
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 32, height: 32,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE1F5EE),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '${widget.index}',
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1D9E75)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.question,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF1A1A2E)),
                      maxLines: _expanded ? null : 2,
                      overflow: _expanded
                          ? TextOverflow.visible
                          : TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(Icons.keyboard_arrow_down_rounded,
                        color: Colors.grey[400], size: 22),
                  ),
                ],
              ),
            ),
          ),

          // ── Réponse (expandable) ───────────────────────────────────────
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(58, 0, 14, 14),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FBF7),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: const Color(0xFF1D9E75).withOpacity(0.2)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lightbulb_outline_rounded,
                        color: Color(0xFF1D9E75), size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.reponse,
                        style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF1A1A2E),
                            height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 200),
          ),
        ],
      ),
    );
  }
}