import 'package:flutter/material.dart';
import '../../constants.dart';
import '../../models/filiere.dart';
import '../../models/matiere.dart';
import '../../services/admin_service.dart';
import '../../widgets/matiere_card.dart';

class MatiereScreen extends StatefulWidget {
  const MatiereScreen({super.key});

  @override
  State<MatiereScreen> createState() => _MatiereScreenState();
}

class _MatiereScreenState extends State<MatiereScreen> {
  List<Filiere> _filieres         = [];
  Filiere?      _selectedFiliere;
  List<Matiere> _matieres         = [];
  bool          _loadingFilieres  = true;
  bool          _loadingMatieres  = false;
  String?       _error;

  @override
  void initState() {
    super.initState();
    _loadFilieres();
  }

  Future<void> _loadFilieres() async {
    try {
      final list = await AdminService.getFilieres();
      if (mounted) {
        setState(() {
          _filieres        = list;
          _loadingFilieres = false;
          if (list.isNotEmpty) {
            _selectedFiliere = list.first;
            _loadMatieres();
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() { _loadingFilieres = false; _error = e.toString(); });
      }
    }
  }

  Future<void> _loadMatieres() async {
    if (_selectedFiliere == null) return;
    setState(() { _loadingMatieres = true; _error = null; });
    try {
      final list =
          await AdminService.getMatieres(_selectedFiliere!.id);
      if (mounted) setState(() { _matieres = list; _loadingMatieres = false; });
    } catch (e) {
      if (mounted) {
        setState(() { _error = e.toString(); _loadingMatieres = false; });
      }
    }
  }

  // ── Dialogue créer / modifier ─────────────────────────────
  Future<void> _showDialog({Matiere? existing}) async {
    final nomCtrl  = TextEditingController(text: existing?.nom);
    final semCtrl  = TextEditingController(text: existing?.semestre);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(existing == null ? 'Nouvelle matière' : 'Modifier la matière',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nomCtrl,
              decoration: const InputDecoration(
                  labelText: 'Nom *', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: semCtrl,
              decoration: const InputDecoration(
                  labelText: 'Semestre (ex: S1)',
                  border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: kPrimary),
            child: Text(existing == null ? 'Créer' : 'Enregistrer',
                style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final nom = nomCtrl.text.trim();
    final sem = semCtrl.text.trim();
    if (nom.isEmpty) return;

    try {
      if (existing == null) {
        await AdminService.createMatiere(
          filiereId: _selectedFiliere!.id,
          nom:       nom,
          semestre:  sem.isEmpty ? null : sem,
        );
      } else {
        await AdminService.updateMatiere(
            existing.id, nom, sem.isEmpty ? null : sem);
      }
      await _loadMatieres();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Erreur : $e'), backgroundColor: Colors.red));
      }
    }
  }

  Future<void> _delete(Matiere m) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Supprimer la matière ?',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
            'Voulez-vous supprimer "${m.nom}" ?\nCette action est irréversible.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Annuler',
                  style: TextStyle(color: Colors.grey[600]))),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await AdminService.deleteMatiere(m.id);
      await _loadMatieres();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Erreur : $e'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      floatingActionButton: _selectedFiliere == null
          ? null
          : FloatingActionButton(
              onPressed: () => _showDialog(),
              backgroundColor: kPrimary,
              child: const Icon(Icons.add_rounded, color: Colors.white),
            ),
      body: Column(
        children: [
          // ── Dropdown filière ────────────────────────────
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 10),
            child: _loadingFilieres
                ? const Center(child: CircularProgressIndicator())
                : DropdownButton<Filiere>(
                    value: _selectedFiliere,
                    hint: const Text('Choisir une filière'),
                    isExpanded: true,
                    underline: const SizedBox(),
                    icon: const Icon(Icons.keyboard_arrow_down_rounded),
                    items: _filieres
                        .map((f) => DropdownMenuItem(
                              value: f,
                              child: Text(f.nom),
                            ))
                        .toList(),
                    onChanged: (f) {
                      setState(() => _selectedFiliere = f);
                      _loadMatieres();
                    },
                  ),
          ),
          const Divider(height: 1),

          // ── Liste matières ──────────────────────────────
          Expanded(
            child: _loadingMatieres
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(_error!,
                                style:
                                    TextStyle(color: Colors.grey[500])),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: _loadMatieres,
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: kPrimary),
                              child: const Text('Réessayer',
                                  style: TextStyle(color: Colors.white)),
                            ),
                          ],
                        ),
                      )
                    : _matieres.isEmpty
                        ? const Center(
                            child: Text('Aucune matière dans cette filière'))
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _matieres.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final m = _matieres[index];
                              return MatiereCard(
                                matiere:  m,
                                onEdit:   () => _showDialog(existing: m),
                                onDelete: () => _delete(m),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
