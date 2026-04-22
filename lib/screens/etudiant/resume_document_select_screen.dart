import 'package:flutter/material.dart';
import '../../models/course_material.dart';
import '../../services/summary_service.dart';
import 'summary_history_screen.dart';
import 'summary_loading_screen.dart';

class ResumeDocumentSelectScreen extends StatefulWidget {
  final int    matiereId;
  final String matiereNom;

  const ResumeDocumentSelectScreen({
    super.key,
    required this.matiereId,
    required this.matiereNom,
  });

  @override
  State<ResumeDocumentSelectScreen> createState() =>
      _ResumeDocumentSelectScreenState();
}

class _ResumeDocumentSelectScreenState
    extends State<ResumeDocumentSelectScreen> {

  List<CoursMaterial> _fichiers         = [];
  List<int>           _selectedIds      = [];
  Set<int>            _resumesExistants = {};
  bool                _isLoading        = true;
  String?             _error;

  @override
  void initState() {
    super.initState();
    _loadFichiers();
  }

  // ── Charger les fichiers + détecter résumés existants ────────────────────

  Future<void> _loadFichiers() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final list = await SummaryService.getFichiersByMatiere(widget.matiereId);

      final existants = <int>{};
      for (final f in list) {
        if (f.summary.isNotEmpty && !f.summary.startsWith('❌')) {
          existants.add(f.idSupport);
        } else {
          try {
            final saved = await SummaryService.getSavedSummary(f.idSupport);
            if (saved != null && saved.isNotEmpty) existants.add(f.idSupport);
          } catch (_) {}
        }
      }

      if (mounted) {
        setState(() {
          _fichiers         = list;
          _selectedIds      = list.map((f) => f.idSupport).toList();
          _resumesExistants = existants;
          _isLoading        = false;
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

  void _toggle(int id, bool selected) {
    setState(() {
      if (selected) { _selectedIds.add(id); }
      else          { _selectedIds.remove(id); }
    });
  }

  bool get _selectionHasExisting =>
      _selectedIds.any((id) => _resumesExistants.contains(id));

  // ── Bouton principal ──────────────────────────────────────────────────────

  Future<void> _onGenerer() async {
    if (_selectedIds.isEmpty) return;
    if (_selectionHasExisting) {
      await _showChoixDialog();
    } else {
      _goLoading(forceRegenerate: false);
    }
  }

  void _goLoading({required bool forceRegenerate}) {
    final selected = _fichiers
        .where((f) => _selectedIds.contains(f.idSupport))
        .toList();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SummaryLoadingScreen(
          matiereId:       widget.matiereId,
          matiereNom:      widget.matiereNom,
          fichiers:        selected,
          forceRegenerate: forceRegenerate,
        ),
      ),
    );
  }

  void _goHistorique() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SummaryHistoryScreen(
          matiereId:  widget.matiereId,
          matiereNom: widget.matiereNom,
        ),
      ),
    );
  }

  // ── Popup résumés existants ───────────────────────────────────────────────

  Future<void> _showChoixDialog() async {
    final nbExistants = _selectedIds
        .where((id) => _resumesExistants.contains(id))
        .length;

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
              Container(
                width: 56, height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFF7B3FC4).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.auto_stories_rounded,
                    color: Color(0xFF7B3FC4), size: 28),
              ),
              const SizedBox(height: 16),
              const Text('Résumés déjà existants',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A2E))),
              const SizedBox(height: 8),
              Text(
                '$nbExistants document${nbExistants > 1 ? 's ont' : ' a'} '
                    'déjà un résumé généré. Que souhaitez-vous faire ?',
                style: TextStyle(
                    fontSize: 13, color: Colors.grey[600], height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              _ResumeDialogOption(
                icon: Icons.history_rounded,
                iconColor: const Color(0xFF185FA5),
                iconBg: const Color(0xFFE3F0FC),
                title: 'Voir les résumés existants',
                subtitle: 'Consulter les résumés déjà générés',
                onTap: () => Navigator.pop(ctx, 'historique'),
              ),
              const SizedBox(height: 10),

              _ResumeDialogOption(
                icon: Icons.auto_awesome_rounded,
                iconColor: const Color(0xFF7B3FC4),
                iconBg: const Color(0xFFF3EAFE),
                title: 'Compléter les résumés',
                subtitle: 'Générer uniquement les documents sans résumé',
                onTap: () => Navigator.pop(ctx, 'completer'),
              ),
              const SizedBox(height: 10),

              _ResumeDialogOption(
                icon: Icons.refresh_rounded,
                iconColor: const Color(0xFF1D9E75),
                iconBg: const Color(0xFFE1F5EE),
                title: 'Tout regénérer',
                subtitle: 'Écraser et regénérer tous les résumés',
                onTap: () => Navigator.pop(ctx, 'regenerer'),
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
    if (choice == 'historique')     { _goHistorique(); }
    else if (choice == 'completer') { _goLoading(forceRegenerate: false); }
    else if (choice == 'regenerer') { _goLoading(forceRegenerate: true); }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF7B3FC4),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Résumé IA',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            Text(widget.matiereNom,
                style: const TextStyle(fontSize: 11, color: Colors.white70),
                overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(
          child: CircularProgressIndicator(color: Color(0xFF7B3FC4)))
          : _error != null
          ? _buildError()
          : _fichiers.isEmpty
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
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF7B3FC4).withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.auto_stories_rounded,
                  size: 52, color: Color(0xFF7B3FC4)),
            ),
            const SizedBox(height: 20),
            const Text('Aucun document disponible',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E))),
            const SizedBox(height: 8),
            Text(
              'Importez des cours pour générer des résumés IA.',
              style: TextStyle(fontSize: 13, color: Colors.grey[500]),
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
            const Icon(Icons.error_outline_rounded,
                size: 48, color: Colors.red),
            const SizedBox(height: 12),
            Text(_error!,
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadFichiers,
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              label: const Text('Réessayer',
                  style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7B3FC4)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    return Column(
      children: [

        // ── Bandeau info ──────────────────────────────────
        Container(
          width: double.infinity,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF7B3FC4).withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline_rounded,
                  color: Color(0xFF7B3FC4), size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Sélectionnez les cours à inclure dans vos résumés IA.',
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
            itemCount: _fichiers.length,
            itemBuilder: (context, index) {
              final f         = _fichiers[index];
              final selected  = _selectedIds.contains(f.idSupport);
              final hasResume = _resumesExistants.contains(f.idSupport);
              final nom       = f.title.isNotEmpty
                  ? f.title
                  : 'Document ${f.idSupport}';

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected
                        ? const Color(0xFF7B3FC4)
                        : Colors.grey[200]!,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: CheckboxListTile(
                  value: selected,
                  onChanged: (val) => _toggle(f.idSupport, val ?? false),
                  activeColor: const Color(0xFF7B3FC4),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          nom,
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF1A1A2E)),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (hasResume)
                        Container(
                          margin: const EdgeInsets.only(left: 6),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF7B3FC4).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text('Résumé ✓',
                              style: TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFF7B3FC4),
                                  fontWeight: FontWeight.w600)),
                        ),
                    ],
                  ),
                  subtitle: f.type.isNotEmpty
                      ? Text(f.type,
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey[500]))
                      : null,
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF7B3FC4).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.picture_as_pdf_rounded,
                      color: selected
                          ? const Color(0xFF7B3FC4)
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() =>
                  _selectedIds =
                      _fichiers.map((f) => f.idSupport).toList()),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF7B3FC4),
                    side: const BorderSide(color: Color(0xFF7B3FC4)),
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
                  onPressed: () => setState(() => _selectedIds = []),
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

        // ── Voir mes résumés existants ────────────────────
        if (_resumesExistants.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _goHistorique,
                icon: const Icon(Icons.history_rounded,
                    color: Color(0xFF7B3FC4), size: 18),
                label: const Text(
                  'Voir mes résumés existants',
                  style: TextStyle(
                      color: Color(0xFF7B3FC4),
                      fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF7B3FC4)),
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
              onPressed: _selectedIds.isEmpty ? null : _onGenerer,
              icon: const Icon(Icons.auto_awesome_rounded,
                  color: Colors.white),
              label: Text(
                'Générer les résumés (${_selectedIds.length} '
                    'document${_selectedIds.length > 1 ? 's' : ''})',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7B3FC4),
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

class _ResumeDialogOption extends StatelessWidget {
  final IconData     icon;
  final Color        iconColor;
  final Color        iconBg;
  final String       title;
  final String       subtitle;
  final VoidCallback onTap;

  const _ResumeDialogOption({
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                          fontSize: 11, color: Colors.grey[500])),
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