import 'package:flutter/material.dart';
import '../../services/flashcard_service.dart';
import 'flashcard_loading_screen.dart';
import 'flashcard_review_screen.dart';

class FlashcardDocumentSelectScreen extends StatefulWidget {
  final int    matiereId;
  final String matiereNom;
  final bool   hasExisting;

  const FlashcardDocumentSelectScreen({
    super.key,
    required this.matiereId,
    required this.matiereNom,
    required this.hasExisting,
  });

  @override
  State<FlashcardDocumentSelectScreen> createState() =>
      _FlashcardDocumentSelectScreenState();
}

class _FlashcardDocumentSelectScreenState
    extends State<FlashcardDocumentSelectScreen> {

  List<String> _allDocuments = [];
  List<String> _selectedDocs = [];
  bool         _isLoading    = true;
  String?      _error;
  bool         _hasExisting  = false;

  @override
  void initState() {
    super.initState();
    _hasExisting = widget.hasExisting;
    _loadDocuments();
    // Vérifier depuis le serveur pour être sûr
    FlashcardService.hasFlashcards(widget.matiereId).then((v) {
      if (mounted) setState(() => _hasExisting = v);
    });
  }

  Future<void> _loadDocuments() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final docs = await FlashcardService.getDocuments(widget.matiereId);
      if (mounted) {
        setState(() {
          _allDocuments = docs;
          _selectedDocs = List.from(docs);
          _isLoading    = false;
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

  // ── Logique principale ────────────────────────────────────────────────────

  Future<void> _onGenererPressed() async {
    if (_selectedDocs.isEmpty) return;

    // Si pas de flashcards existantes → générer directement
    if (!_hasExisting) {
      _goLoading(forceRegenerate: false);
      return;
    }

    // Si flashcards existantes → vérifier si les fichiers sont identiques
    try {
      final sameFiles = await FlashcardService.checkSameFiles(
        matiereId:         widget.matiereId,
        selectedFilenames: _selectedDocs,
      );

      if (!mounted) return;

      if (sameFiles) {
        // Mêmes fichiers → proposer de voir ou regénérer
        _showChoixDialog();
      } else {
        // Fichiers différents → regénérer automatiquement
        _goLoading(forceRegenerate: true);
      }
    } catch (_) {
      _goLoading(forceRegenerate: false);
    }
  }

  Future<void> _showChoixDialog() async {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Flashcards existantes',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        content: const Text(
          'Des flashcards existent déjà pour ces documents.\n\n'
          'Voulez-vous les consulter ou générer de nouvelles flashcards ?',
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
            child: const Text('Regénérer',
                style: TextStyle(color: Colors.white, fontSize: 13)),
          ),
        ],
      ),
    );

    if (!mounted || choice == null) return;

    if (choice == 'voir') {
      _voirExistantes();
    } else {
      _goLoading(forceRegenerate: true);
    }
  }

  Future<void> _voirExistantes() async {
    try {
      final result =
          await FlashcardService.getMesFlashcards(widget.matiereId);
      if (!mounted) return;
      Navigator.push(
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString().replaceAll('Exception: ', '')),
        backgroundColor: Colors.red,
      ));
    }
  }

  void _goLoading({required bool forceRegenerate}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FlashcardLoadingScreen(
          matiereId:         widget.matiereId,
          matiereNom:        widget.matiereNom,
          selectedFilenames: List.from(_selectedDocs),
          forceRegenerate:   forceRegenerate,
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
            const Text('Choisir les documents',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            Text(widget.matiereNom,
                style: const TextStyle(fontSize: 11, color: Colors.white70),
                overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF1D9E75)))
          : _error != null
              ? _buildError()
              : _allDocuments.isEmpty
                  ? _buildVide()
                  : _buildBody(),
    );
  }

  Widget _buildVide() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFFE1F5EE),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.folder_open_rounded,
                  color: Color(0xFF1D9E75), size: 32),
            ),
            const SizedBox(height: 16),
            const Text('Aucun document disponible',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E))),
            const SizedBox(height: 8),
            Text(
              'Importez d\'abord un cours depuis l\'onglet Upload.',
              style: TextStyle(fontSize: 13, color: Colors.grey[500], height: 1.5),
              textAlign: TextAlign.center,
            ),
          ],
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
              onPressed: _loadDocuments,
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

  Widget _buildBody() {
    return Column(
      children: [

        // ── Info ──────────────────────────────────────────────────────────
        Container(
          width: double.infinity,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFE1F5EE),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline_rounded,
                  color: Color(0xFF1D9E75), size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Sélectionnez les cours à inclure dans vos flashcards.',
                  style: TextStyle(
                      fontSize: 13, color: Color(0xFF1A1A2E), height: 1.4),
                ),
              ),
            ],
          ),
        ),

        // ── Liste des documents ───────────────────────────────────────────
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _allDocuments.length,
            itemBuilder: (context, index) {
              final doc      = _allDocuments[index];
              final selected = _selectedDocs.contains(doc);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected ? const Color(0xFF1D9E75) : Colors.grey[200]!,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: CheckboxListTile(
                  value: selected,
                  onChanged: (val) {
                    setState(() {
                      if (val == true) {
                        _selectedDocs.add(doc);
                      } else {
                        _selectedDocs.remove(doc);
                      }
                    });
                  },
                  activeColor: const Color(0xFF1D9E75),
                  title: Text(
                    doc,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF1A1A2E)),
                    overflow: TextOverflow.ellipsis,
                  ),
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE1F5EE),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.picture_as_pdf_rounded,
                      color: selected ? const Color(0xFF1D9E75) : Colors.grey,
                      size: 20,
                    ),
                  ),
                  controlAffinity: ListTileControlAffinity.trailing,
                ),
              );
            },
          ),
        ),

        // ── Tout sélectionner / désélectionner ────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () =>
                      setState(() => _selectedDocs = List.from(_allDocuments)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF1D9E75),
                    side: const BorderSide(color: Color(0xFF1D9E75)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Tout sélectionner',
                      style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() => _selectedDocs = []),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.grey[600],
                    side: BorderSide(color: Colors.grey[400]!),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Tout désélectionner',
                      style: TextStyle(fontSize: 12)),
                ),
              ),
            ],
          ),
        ),

        // ── Voir mes flashcards existantes ────────────────────────────────
        if (_hasExisting)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _voirExistantes,
                icon: const Icon(Icons.style_rounded,
                    color: Color(0xFF1D9E75), size: 18),
                label: const Text(
                  'Voir mes flashcards existantes',
                  style: TextStyle(
                      color: Color(0xFF1D9E75),
                      fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF1D9E75)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ),

        // ── Bouton Générer ────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _selectedDocs.isEmpty ? null : _onGenererPressed,
              icon: const Icon(Icons.style_rounded, color: Colors.white),
              label: Text(
                'Générer les flashcards (${_selectedDocs.length} '
                'document${_selectedDocs.length > 1 ? 's' : ''})',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1D9E75),
                disabledBackgroundColor: Colors.grey[300],
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
