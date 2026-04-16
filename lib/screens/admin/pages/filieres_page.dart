import 'package:flutter/material.dart';
import '../../../constants.dart';
import '../../../models/etudiant_stats.dart';
import '../../../models/filiere.dart';
import '../../../models/matiere.dart';
import '../../../services/admin_service.dart';
import '../widgets/confirmation_dialog.dart';

class FilieresPage extends StatefulWidget {
  const FilieresPage({super.key});

  @override
  State<FilieresPage> createState() => _FilieresPageState();
}

class _FilieresPageState extends State<FilieresPage> {
  List<Filiere>       _filieres  = [];
  List<EtudiantStats> _etudiants = [];
  // ← Map pour stocker les matières déjà chargées
  Map<int, List<Matiere>> _matieres = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final filieres  = await AdminService.getFilieres();
      final etudiants = await AdminService.getEtudiants();

      // ← Charger les matières de TOUTES les filières en même temps
      final Map<int, List<Matiere>> allMatieres = {};
      for (final f in filieres) {
        try {
          allMatieres[f.id] = await AdminService.getMatieres(f.id);
        } catch (_) {
          allMatieres[f.id] = [];
        }
      }

      if (mounted) {
        setState(() {
          _filieres  = filieres;
          _etudiants = etudiants;
          _matieres  = allMatieres;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError('Erreur chargement : $e');
      }
    }
  }

  // ← Recharger les matières d'une seule filière (après CRUD)
  Future<void> _reloadMatieres(int filiereId) async {
    try {
      final list = await AdminService.getMatieres(filiereId);
      if (mounted) {
        setState(() => _matieres[filiereId] = list);
      }
    } catch (_) {}
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: kPrimary),
    );
  }

  Future<void> _showFiliereDialog({Filiere? existing}) async {
    final nomCtrl  = TextEditingController(text: existing?.nom ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          existing == null ? 'Nouvelle filière' : 'Modifier la filière',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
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
              controller: descCtrl,
              decoration: const InputDecoration(
                  labelText: 'Description', border: OutlineInputBorder()),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Annuler', style: TextStyle(color: Colors.grey[600])),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: kPrimary),
            child: Text(
              existing == null ? 'Créer' : 'Enregistrer',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    final nom  = nomCtrl.text.trim();
    final desc = descCtrl.text.trim();
    if (nom.isEmpty) return;

    try {
      if (existing == null) {
        await AdminService.createFiliere(nom, desc.isEmpty ? null : desc);
        _showSuccess('Filière créée avec succès');
      } else {
        await AdminService.updateFiliere(
            existing.id, nom, desc.isEmpty ? null : desc);
        _showSuccess('Filière modifiée avec succès');
      }
      await _load(); // recharger tout
    } catch (e) {
      _showError('Erreur : $e');
    }
  }

  Future<void> _deleteFiliere(Filiere f) async {
    final confirmed = await showConfirmationDialog(
      context,
      'Supprimer la filière ?',
      'Voulez-vous supprimer "${f.nom}" ?\nCette action est irréversible.',
    );
    if (confirmed != true) return;

    try {
      await AdminService.deleteFiliere(f.id);
      _showSuccess('Filière supprimée');
      await _load();
    } catch (e) {
      _showError('Erreur : $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showFiliereDialog(),
        backgroundColor: kPrimary,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : RefreshIndicator(
        color: kPrimary,
        onRefresh: _load,
        child: _filieres.isEmpty
            ? const Center(
            child: Text('Aucune filière',
                style: TextStyle(color: Colors.grey)))
            : ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: _filieres.length,
          itemBuilder: (context, index) {
            final f = _filieres[index];
            final etudiantsDeFil = _etudiants
                .where((e) => e.filiere == f.nom)
                .toList();
            // ← passer les matières déjà chargées
            final matieresDeFil = _matieres[f.id] ?? [];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _FiliereExpansionCard(
                filiere:   f,
                etudiants: etudiantsDeFil,
                // ← passer les matières et le callback
                matieres:  matieresDeFil,
                onEdit:    () => _showFiliereDialog(existing: f),
                onDelete:  () => _deleteFiliere(f),
                onMatiereChanged: () => _reloadMatieres(f.id),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _FiliereExpansionCard extends StatefulWidget {
  final Filiere             filiere;
  final List<EtudiantStats> etudiants;
  final List<Matiere>       matieres;       // ← reçu du parent
  final VoidCallback        onEdit;
  final VoidCallback        onDelete;
  final VoidCallback        onMatiereChanged; // ← callback léger

  const _FiliereExpansionCard({
    required this.filiere,
    required this.etudiants,
    required this.matieres,
    required this.onEdit,
    required this.onDelete,
    required this.onMatiereChanged,
  });

  @override
  State<_FiliereExpansionCard> createState() => _FiliereExpansionCardState();
}

class _FiliereExpansionCardState extends State<_FiliereExpansionCard> {
  bool _expanded = false;
  int  _tabIndex = 0;

  Future<void> _showMatiereDialog({Matiere? existing}) async {
    final nomCtrl = TextEditingController(text: existing?.nom ?? '');
    String? selectedSem = existing?.semestre;
    const semestres = ['S1', 'S2', 'S3', 'S4', 'S5', 'S6'];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            existing == null ? 'Nouvelle matière' : 'Modifier la matière',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nomCtrl,
                decoration: const InputDecoration(
                    labelText: 'Nom *', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedSem,
                decoration: const InputDecoration(
                    labelText: 'Semestre', border: OutlineInputBorder()),
                items: semestres
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) => setDlg(() => selectedSem = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Annuler', style: TextStyle(color: Colors.grey[600])),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: kPrimary),
              child: Text(
                existing == null ? 'Créer' : 'Enregistrer',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;
    final nom = nomCtrl.text.trim();
    if (nom.isEmpty) return;

    try {
      if (existing == null) {
        await AdminService.createMatiere(
          filiereId: widget.filiere.id,
          nom:       nom,
          semestre:  selectedSem,
        );
      } else {
        await AdminService.updateMatiere(existing.id, nom, selectedSem);
      }
      // ← juste recharger les matières de cette filière, pas toute la page
      widget.onMatiereChanged();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _deleteMatiere(Matiere m) async {
    final confirmed = await showConfirmationDialog(
      context,
      'Supprimer la matière ?',
      'Voulez-vous supprimer "${m.nom}" ?',
    );
    if (confirmed != true) return;

    try {
      await AdminService.deleteMatiere(m.id);
      // ← juste recharger les matières de cette filière
      widget.onMatiereChanged();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // ← utiliser widget.matieres directement (déjà chargées)
    final matieres = widget.matieres;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: Colors.white,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          onExpansionChanged: (expanded) {
            setState(() => _expanded = expanded);
          },
          leading: Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              color: kPrimary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.school_rounded, color: kPrimary, size: 22),
          ),
          title: Text(
            widget.filiere.nom,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          // ← affiche le bon nombre dès le début
          subtitle: Text(
            '${matieres.length} matière${matieres.length > 1 ? 's' : ''}',
            style: TextStyle(fontSize: 12, color: Colors.grey[500]),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 20),
                color: kSecondary,
                onPressed: widget.onEdit,
                tooltip: 'Modifier',
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                color: Colors.red,
                onPressed: widget.onDelete,
                tooltip: 'Supprimer',
              ),
              Icon(
                _expanded
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                color: Colors.grey[400],
              ),
            ],
          ),
          children: [
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      _TabButton(
                        label: 'Matières',
                        selected: _tabIndex == 0,
                        onTap: () => setState(() => _tabIndex = 0),
                      ),
                      const SizedBox(width: 8),
                      _TabButton(
                        label: 'Étudiants (${widget.etudiants.length})',
                        selected: _tabIndex == 1,
                        onTap: () => setState(() => _tabIndex = 1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  IndexedStack(
                    index: _tabIndex,
                    children: [
                      _MatieresTab(
                        matieres:  matieres,
                        isLoading: false,
                        onAdd:     () => _showMatiereDialog(),
                        onEdit:    (m) => _showMatiereDialog(existing: m),
                        onDelete:  _deleteMatiere,
                      ),
                      _EtudiantsTab(etudiants: widget.etudiants),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final String       label;
  final bool         selected;
  final VoidCallback onTap;

  const _TabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? kPrimary : kPrimary.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : kPrimary,
          ),
        ),
      ),
    );
  }
}

class _MatieresTab extends StatelessWidget {
  final List<Matiere>          matieres;
  final bool                   isLoading;
  final VoidCallback           onAdd;
  final void Function(Matiere) onEdit;
  final void Function(Matiere) onDelete;

  const _MatieresTab({
    required this.matieres,
    required this.isLoading,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Ajouter une matière'),
          style: TextButton.styleFrom(foregroundColor: kPrimary),
        ),
        if (isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(color: kPrimary),
            ),
          )
        else if (matieres.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text('Aucune matière',
                style: TextStyle(color: Colors.grey[500])),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: matieres.length,
            separatorBuilder: (_, __) =>
            const Divider(height: 1, indent: 12),
            itemBuilder: (context, i) {
              final m = matieres[i];
              return ListTile(
                dense: true,
                leading: Container(
                  width: 34, height: 34,
                  decoration: BoxDecoration(
                    color: kSecondary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.book_outlined,
                      color: kSecondary, size: 18),
                ),
                title: Text(m.nom,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
                subtitle: m.semestre != null
                    ? Text(m.semestre!,
                    style: const TextStyle(fontSize: 11))
                    : null,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: () => onEdit(m),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(Icons.edit_outlined,
                            size: 18, color: kSecondary),
                      ),
                    ),
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: () => onDelete(m),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(Icons.delete_outline,
                            size: 18, color: Colors.red),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

class _EtudiantsTab extends StatelessWidget {
  final List<EtudiantStats> etudiants;
  const _EtudiantsTab({required this.etudiants});

  @override
  Widget build(BuildContext context) {
    if (etudiants.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text('Aucun étudiant dans cette filière',
            style: TextStyle(color: Colors.grey[500])),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: etudiants.length,
      separatorBuilder: (_, __) => const Divider(height: 1, indent: 12),
      itemBuilder: (context, i) {
        final e = etudiants[i];
        final total = e.totalDocs;
        return ListTile(
          dense: true,
          leading: CircleAvatar(
            radius: 18,
            backgroundColor: kPrimary.withOpacity(0.15),
            child: Text(
              e.initiales,
              style: const TextStyle(
                  color: kPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 12),
            ),
          ),
          title: Text(
            e.nomComplet.isNotEmpty ? e.nomComplet : e.nom,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600),
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: total > 0
                  ? kPrimary.withOpacity(0.1)
                  : Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              total > 0
                  ? '$total doc${total > 1 ? 's' : ''}'
                  : 'Aucun',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: total > 0 ? kPrimary : Colors.red,
              ),
            ),
          ),
        );
      },
    );
  }
}