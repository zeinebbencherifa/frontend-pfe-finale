import 'package:flutter/material.dart';
import '../../models/course_material.dart';
import '../../services/summary_service.dart';
import 'summary_list_screen.dart';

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

  List<CoursMaterial> _fichiers    = [];
  List<int>           _selectedIds = [];
  bool                _isLoading   = true;
  String?             _error;

  @override
  void initState() {
    super.initState();
    _loadFichiers();
  }

  // ── Charger les fichiers via SummaryService ───────────────────────────────

  Future<void> _loadFichiers() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final list = await SummaryService.getFichiersByMatiere(widget.matiereId); // ✅ corrigé
      if (mounted) {
        setState(() {
          _fichiers    = list;
          _selectedIds = list.map((f) => f.idSupport).toList(); // tout sélectionné par défaut
          _isLoading   = false;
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

  // ── Toggle sélection ──────────────────────────────────────────────────────

  void _toggle(int id, bool selected) {
    setState(() {
      if (selected) {
        _selectedIds.add(id);
      } else {
        _selectedIds.remove(id);
      }
    });
  }

  // ── Naviguer vers SummaryListScreen ──────────────────────────────────────

  void _onContinuer() {
    final selected = _fichiers
        .where((f) => _selectedIds.contains(f.idSupport))
        .toList();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SummaryListScreen(
          matiereId:  widget.matiereId,
          matiereNom: widget.matiereNom,
          fichiers:   selected,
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
        backgroundColor: const Color(0xFF7B3FC4),
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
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

  // ── État vide ─────────────────────────────────────────────────────────────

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

  // ── État erreur ───────────────────────────────────────────────────────────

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

  // ── Liste des documents ───────────────────────────────────────────────────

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

        // ── Liste ─────────────────────────────────────────
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _fichiers.length,
            itemBuilder: (context, index) {
              final f        = _fichiers[index];
              final selected = _selectedIds.contains(f.idSupport);
              final nom      = f.title.isNotEmpty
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
                  title: Text(
                    nom,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF1A1A2E)),
                    overflow: TextOverflow.ellipsis,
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
                  onPressed: () => setState(
                          () => _selectedIds =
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

        // ── Bouton Continuer ──────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _selectedIds.isEmpty ? null : _onContinuer,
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