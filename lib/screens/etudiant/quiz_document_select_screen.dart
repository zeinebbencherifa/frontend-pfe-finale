import 'package:flutter/material.dart';
import '../../services/quiz_service.dart';
import 'quiz_history_screen.dart';
import 'quiz_loading_screen.dart';

class QuizDocumentSelectScreen extends StatefulWidget {
  final int    matiereId;
  final String matiereNom;

  const QuizDocumentSelectScreen({
    super.key,
    required this.matiereId,
    required this.matiereNom,
  });

  @override
  State<QuizDocumentSelectScreen> createState() =>
      _QuizDocumentSelectScreenState();
}

class _QuizDocumentSelectScreenState
    extends State<QuizDocumentSelectScreen> {
  List<String> _allDocuments = [];
  List<String> _selectedDocs = [];
  bool         _isLoading    = true;
  bool         _hasExisting  = false;
  String?      _error;

  @override
  void initState() {
    super.initState();
    _loadDocuments();
    _checkExisting();
  }

  Future<void> _checkExisting() async {
    try {
      final exists = await QuizService.checkTemplateExists(
          widget.matiereId);
      if (mounted) setState(() => _hasExisting = exists);
    } catch (_) {
      if (mounted) setState(() => _hasExisting = false);
    }
  }

  Future<void> _loadDocuments() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final docs = await QuizService.getDocuments(widget.matiereId);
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

  void _toggleDoc(String doc, bool selected) {
    setState(() {
      if (selected) {
        _selectedDocs.add(doc);
      } else {
        _selectedDocs.remove(doc);
      }
    });
  }

  // ── Logique principale ────────────────────────────────────
  Future<void> _onGenererPressed() async {
    if (_selectedDocs.isEmpty) return;

    // Si pas de quiz existant → générer directement
    if (!_hasExisting) {
      _goLoading(forceRegenerate: false);
      return;
    }

    // Si quiz existant → vérifier si les fichiers sont identiques
    try {
      final sameFiles = await QuizService.checkSameFiles(
        matiereId:         widget.matiereId,
        selectedFilenames: _selectedDocs,
      );

      if (!mounted) return;

      if (sameFiles) {
        // Mêmes fichiers → proposer de repasser ou regénérer
        _showChoixDialog();
      } else {
        // Fichiers différents → regénérer automatiquement
        _goLoading(forceRegenerate: true);
      }
    } catch (_) {
      // En cas d'erreur → générer normalement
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
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFFE1F5EE),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.quiz_rounded,
                    color: Color(0xFF1D9E75), size: 28),
              ),
              const SizedBox(height: 16),

              // ── Titre ──────────────────────────────────────
              const Text(
                'Quiz déjà existant',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E)),
              ),
              const SizedBox(height: 8),

              // ── Sous-titre ────────────────────────────────
              Text(
                'Un quiz a déjà été généré avec ces documents. Que souhaitez-vous faire ?',
                style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                    height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              // ── Option 1 : Repasser ────────────────────────
              _DialogOption(
                icon: Icons.replay_rounded,
                iconColor: const Color(0xFF185FA5),
                iconBg: const Color(0xFFE3F0FC),
                title: 'Repasser le quiz',
                subtitle: 'Répondre aux mêmes questions',
                onTap: () => Navigator.pop(ctx, 'repasser'),
              ),
              const SizedBox(height: 10),

              // ── Option 2 : Regénérer ───────────────────────
              _DialogOption(
                icon: Icons.auto_awesome_rounded,
                iconColor: const Color(0xFF1D9E75),
                iconBg: const Color(0xFFE1F5EE),
                title: 'Nouvelles questions',
                subtitle: 'Regénérer un quiz avec ces fichiers',
                onTap: () => Navigator.pop(ctx, 'nouveau'),
              ),
              const SizedBox(height: 10),

              // ── Option 3 : Voir historique ─────────────────
              _DialogOption(
                icon: Icons.history_rounded,
                iconColor: const Color(0xFF7B3FC4),
                iconBg: const Color(0xFFF3EAFE),
                title: 'Voir mes quiz existants',
                subtitle: 'Consulter l\'historique des quiz',
                onTap: () => Navigator.pop(ctx, 'historique'),
              ),

              const SizedBox(height: 16),

              // ── Annuler ────────────────────────────────────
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

    if (choice == 'repasser') {
      _goLoading(forceRegenerate: false);
    } else if (choice == 'nouveau') {
      _goLoading(forceRegenerate: true);
    } else if (choice == 'historique') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => QuizHistoryScreen(
            matiereId:  widget.matiereId,
            matiereNom: widget.matiereNom,
          ),
        ),
      );
    }
  }

  void _goLoading({required bool forceRegenerate}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuizLoadingScreen(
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
          child: CircularProgressIndicator(
              color: Color(0xFF1D9E75)))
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
                  fontSize: 13,
                  color: Colors.grey[500],
                  height: 1.5),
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
              onPressed: () {
                setState(() { _isLoading = true; _error = null; });
                _loadDocuments();
              },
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
                  'Sélectionnez les cours à inclure dans votre quiz.',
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
                  onChanged: (val) =>
                      _toggleDoc(doc, val ?? false),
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
                          () => _selectedDocs =
                          List.from(_allDocuments)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF1D9E75),
                    side: const BorderSide(
                        color: Color(0xFF1D9E75)),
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

        // ── Voir mes quiz ─────────────────────────────────
        if (_hasExisting)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => QuizHistoryScreen(
                      matiereId:  widget.matiereId,
                      matiereNom: widget.matiereNom,
                    ),
                  ),
                ),
                icon: const Icon(Icons.history_rounded,
                    color: Color(0xFF1D9E75), size: 18),
                label: const Text(
                  'Voir mes quiz',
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
              onPressed: _selectedDocs.isEmpty
                  ? null
                  : _onGenererPressed,
              icon: const Icon(Icons.quiz_rounded,
                  color: Colors.white),
              label: Text(
                'Générer le quiz (${_selectedDocs.length} '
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

// ── Widget réutilisable pour une option du dialogue ──────────────────────────

class _DialogOption extends StatelessWidget {
  final IconData icon;
  final Color    iconColor;
  final Color    iconBg;
  final String   title;
  final String   subtitle;
  final VoidCallback onTap;

  const _DialogOption({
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
                borderRadius: BorderRadius.circular(10),
              ),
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