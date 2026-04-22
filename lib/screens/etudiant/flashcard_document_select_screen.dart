import 'package:flutter/material.dart';
import '../../services/flashcard_service.dart';
import 'flashcard_history_screen.dart';
import 'flashcard_loading_screen.dart';

class FlashcardDocumentSelectScreen extends StatefulWidget {
  final int    matiereId;
  final String matiereNom;

  const FlashcardDocumentSelectScreen({
    super.key,
    required this.matiereId,
    required this.matiereNom,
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
  bool         _hasExisting  = false;
  String?      _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final results = await Future.wait([
        FlashcardService.getDocuments(widget.matiereId),
        FlashcardService.hasFlashcards(widget.matiereId),
      ]);
      if (mounted) {
        final docs   = results[0] as List<String>;
        final exists = results[1] as bool;
        setState(() {
          _allDocuments = docs;
          _selectedDocs = List.from(docs);
          _hasExisting  = exists;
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

  void _toggle(String doc, bool selected) {
    setState(() {
      if (selected) { _selectedDocs.add(doc); }
      else          { _selectedDocs.remove(doc); }
    });
  }

  // ── Logique principale ────────────────────────────────────────────────────

  Future<void> _onGenerer() async {
    if (_selectedDocs.isEmpty) return;

    if (!_hasExisting) {
      _goLoading(forceRegenerate: false);
      return;
    }

    try {
      final sameFiles = await FlashcardService.checkSameFiles(
        matiereId:         widget.matiereId,
        selectedFilenames: _selectedDocs,
      );
      if (!mounted) return;

      if (sameFiles) {
        await _showChoixDialog();
      } else {
        _goLoading(forceRegenerate: true);
      }
    } catch (_) {
      _goLoading(forceRegenerate: false);
    }
  }

  Future<void> _showChoixDialog() async {
    final choice = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Icône ──────────────────────────────────────
              Container(
                width: 56, height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFF1D9E75).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.style_rounded,
                    color: Color(0xFF1D9E75), size: 28),
              ),
              const SizedBox(height: 16),

              // ── Titre ──────────────────────────────────────
              const Text('Flashcards déjà existantes',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A2E))),
              const SizedBox(height: 8),

              // ── Sous-titre ─────────────────────────────────
              Text(
                'Des flashcards existent déjà pour ces documents. '
                    'Que souhaitez-vous faire ?',
                style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                    height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              // ── Option 1 : Réviser ─────────────────────────
              _FlashcardDialogOption(
                icon: Icons.play_arrow_rounded,
                iconColor: const Color(0xFF185FA5),
                iconBg: const Color(0xFFE3F0FC),
                title: 'Réviser les flashcards',
                subtitle: 'Revoir les cartes déjà générées',
                onTap: () => Navigator.pop(ctx, 'reviser'),
              ),
              const SizedBox(height: 10),

              // ── Option 2 : Regénérer ───────────────────────
              _FlashcardDialogOption(
                icon: Icons.auto_awesome_rounded,
                iconColor: const Color(0xFF1D9E75),
                iconBg: const Color(0xFFE1F5EE),
                title: 'Nouvelles flashcards',
                subtitle: 'Regénérer un nouveau set de cartes',
                onTap: () => Navigator.pop(ctx, 'regenerer'),
              ),
              const SizedBox(height: 10),

              // ── Option 3 : Voir historique ─────────────────
              _FlashcardDialogOption(
                icon: Icons.history_rounded,
                iconColor: const Color(0xFF7B3FC4),
                iconBg: const Color(0xFFF3EAFE),
                title: 'Voir mes flashcards',
                subtitle: 'Consulter l\'historique des flashcards',
                onTap: () => Navigator.pop(ctx, 'historique'),
              ),

              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.pop(ctx, null),
                child: Text('Annuler',
                    style: TextStyle(
                        color: Colors.grey[500], fontSize: 13)),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted || choice == null) return;

    if (choice == 'reviser') {
      _voirExistantes();
    } else if (choice == 'regenerer') {
      _goLoading(forceRegenerate: true);
    } else if (choice == 'historique') {
      _goHistorique();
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
          builder: (_) => FlashcardLoadingScreen(
            matiereId:         widget.matiereId,
            matiereNom:        widget.matiereNom,
            selectedFilenames: List.from(_selectedDocs),
            forceRegenerate:   false,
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

  void _goHistorique() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FlashcardHistoryScreen(
          matiereId:  widget.matiereId,
          matiereNom: widget.matiereNom,
        ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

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
            const Text('Flashcards IA',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.bold)),
            Text(widget.matiereNom,
                style: const TextStyle(
                    fontSize: 11, color: Colors.white70),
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
              width: 64, height: 64,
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
              style: TextStyle(
                  fontSize: 13, color: Colors.grey[500], height: 1.5),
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
            const Icon(Icons.error_outline,
                color: Colors.red, size: 48),
            const SizedBox(height: 12),
            Text(_error!,
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _init,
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

        // ── Info ──────────────────────────────────────────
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
                      fontSize: 13,
                      color: Color(0xFF1A1A2E),
                      height: 1.4),
                ),
              ),
            ],
          ),
        ),

        // ── Liste des documents ───────────────────────────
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
                    color: selected
                        ? const Color(0xFF1D9E75)
                        : Colors.grey[200]!,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: CheckboxListTile(
                  value: selected,
                  onChanged: (val) => _toggle(doc, val ?? false),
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
                      color: selected
                          ? const Color(0xFF1D9E75)
                          : Colors.grey,
                      size: 20,
                    ),
                  ),
                  controlAffinity: ListTileControlAffinity.trailing,
                ),
              );
            },
          ),
        ),

        // ── Tout sélectionner / désélectionner ────────────
        Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(
                          () => _selectedDocs = List.from(_allDocuments)),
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
                  onPressed: () =>
                      setState(() => _selectedDocs = []),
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

        // ── Voir mes flashcards existantes ────────────────
        if (_hasExisting)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _goHistorique,
                icon: const Icon(Icons.history_rounded,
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

        // ── Bouton Générer ────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _selectedDocs.isEmpty ? null : _onGenerer,
              icon: const Icon(Icons.style_rounded,
                  color: Colors.white),
              label: Text(
                'Générer les flashcards (${_selectedDocs.length} '
                    'document${_selectedDocs.length > 1 ? 's' : ''})',
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600),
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

// ── Widget option du dialogue ─────────────────────────────────────────────────

class _FlashcardDialogOption extends StatelessWidget {
  final IconData     icon;
  final Color        iconColor;
  final Color        iconBg;
  final String       title;
  final String       subtitle;
  final VoidCallback onTap;

  const _FlashcardDialogOption({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F6FA),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1A1A2E))),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[500])),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: Colors.grey[400], size: 18),
          ],
        ),
      ),
    );
  }
}