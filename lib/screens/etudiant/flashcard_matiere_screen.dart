import 'package:flutter/material.dart';
import '../../core/storage.dart';
import '../../models/matiere.dart';
import '../../services/admin_service.dart';
import '../../services/flashcard_service.dart';
import 'flashcard_document_select_screen.dart';
import 'flashcard_review_screen.dart';

class FlashcardMatiereScreen extends StatefulWidget {
  const FlashcardMatiereScreen({super.key});

  @override
  State<FlashcardMatiereScreen> createState() => _FlashcardMatiereScreenState();
}

class _FlashcardMatiereScreenState extends State<FlashcardMatiereScreen> {
  List<Matiere>? _matieres;
  Map<int, bool> _hasFlashcards = {};
  String?        _error;
  bool           _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMatieres();
  }

  Future<void> _loadMatieres() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final filiereId = await AppStorage.getFiliereId();
      if (filiereId == null) {
        if (mounted) {
          setState(() {
            _error = 'Aucune filière associée à votre compte.';
            _isLoading = false;
          });
        }
        return;
      }

      final matieres = await AdminService.getMatieresByFiliere(filiereId);

      // Vérifier l'existence des flashcards pour chaque matière en parallèle
      final checks = await Future.wait(
        matieres.map((m) => FlashcardService.hasFlashcards(m.id)),
      );

      final map = <int, bool>{};
      for (var i = 0; i < matieres.length; i++) {
        map[matieres[i].id] = checks[i];
      }

      if (mounted) {
        setState(() {
          _matieres      = matieres;
          _hasFlashcards = map;
          _isLoading     = false;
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

  /// Ouvre directement la review si des flashcards existent,
  /// sinon va vers la sélection de documents.
  Future<void> _onMatiereTap(Matiere m, bool hasExisting) async {
    if (hasExisting) {
      // Proposer : voir existantes OU sélectionner documents
      final choice = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          title: Text(
            m.nom,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          content: const Text(
            'Des flashcards existent pour cette matière.',
            style: TextStyle(fontSize: 13, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'voir'),
              child: const Text('Voir mes flashcards',
                  style: TextStyle(color: Color(0xFF185FA5))),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, 'nouveau'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1D9E75),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Sélectionner documents',
                  style: TextStyle(color: Colors.white, fontSize: 13)),
            ),
          ],
        ),
      );

      if (!mounted || choice == null) return;

      if (choice == 'voir') {
        try {
          final result = await FlashcardService.getMesFlashcards(m.id);
          if (!mounted) return;
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => FlashcardReviewScreen(
                response:   result,
                matiereNom: m.nom,
              ),
            ),
          ).then((_) => _loadMatieres());
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(e.toString().replaceAll('Exception: ', '')),
              backgroundColor: Colors.red,
            ));
          }
        }
        return;
      }
    }

    // Aller vers la sélection de documents
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FlashcardDocumentSelectScreen(
          matiereId:   m.id,
          matiereNom:  m.nom,
          hasExisting: hasExisting,
        ),
      ),
    ).then((_) => _loadMatieres());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1D9E75),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Flashcards IA',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text('Choisissez une matière',
                style: TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF1D9E75)))
          : _error != null
              ? _buildError()
              : _matieres == null || _matieres!.isEmpty
                  ? const Center(
                      child: Text('Aucune matière disponible.',
                          style: TextStyle(color: Colors.grey)))
                  : RefreshIndicator(
                      color: const Color(0xFF1D9E75),
                      onRefresh: _loadMatieres,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _matieres!.length,
                        itemBuilder: (context, index) {
                          final m           = _matieres![index];
                          final hasExisting = _hasFlashcards[m.id] ?? false;
                          return _MatiereCard(
                            matiere:     m,
                            hasExisting: hasExisting,
                            onTap: () => _onMatiereTap(m, hasExisting),
                          );
                        },
                      ),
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
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 12),
            Text(_error!,
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadMatieres,
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1D9E75)),
              child: const Text('Réessayer',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

class _MatiereCard extends StatelessWidget {
  final Matiere      matiere;
  final bool         hasExisting;
  final VoidCallback onTap;

  const _MatiereCard({
    required this.matiere,
    required this.hasExisting,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        color: Colors.white,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                // Icône
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE1F5EE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.menu_book_rounded,
                      color: Color(0xFF1D9E75), size: 24),
                ),
                const SizedBox(width: 14),
                // Infos
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        matiere.nom,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Color(0xFF1A1A2E)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (matiere.semestre != null && matiere.semestre!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            matiere.semestre!,
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[500]),
                          ),
                        ),
                    ],
                  ),
                ),
                // Badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: hasExisting
                        ? const Color(0xFFE1F5EE)
                        : const Color(0xFFE3F2FD),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    hasExisting ? 'Généré' : 'Nouveau',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: hasExisting
                          ? const Color(0xFF1D9E75)
                          : const Color(0xFF1565C0),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.arrow_forward_ios_rounded,
                    size: 14, color: Colors.grey[400]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
