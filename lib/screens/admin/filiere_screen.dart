import 'package:flutter/material.dart';
import '../../constants.dart';
import '../../models/filiere.dart';
import '../../services/admin_service.dart';

class FiliereScreen extends StatefulWidget {
  const FiliereScreen({super.key});

  @override
  State<FiliereScreen> createState() => _FiliereScreenState();
}

class _FiliereScreenState extends State<FiliereScreen> {
  List<Filiere> _filieres  = [];
  bool          _isLoading = true;
  String?       _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final list = await AdminService.getFilieres();
      if (mounted) setState(() { _filieres = list; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  // ── Dialogue créer / modifier ─────────────────────────────
  Future<void> _showDialog({Filiere? existing}) async {
    final nomCtrl  = TextEditingController(text: existing?.nom);
    final descCtrl = TextEditingController(text: existing?.description);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(existing == null ? 'Nouvelle filière' : 'Modifier la filière',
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

    final nom  = nomCtrl.text.trim();
    final desc = descCtrl.text.trim();
    if (nom.isEmpty) return;

    try {
      if (existing == null) {
        await AdminService.createFiliere(nom, desc.isEmpty ? null : desc);
      } else {
        await AdminService.updateFiliere(
            existing.id, nom, desc.isEmpty ? null : desc);
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red));
      }
    }
  }

  // ── Confirmation suppression ──────────────────────────────
  Future<void> _delete(Filiere filiere) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Supprimer la filière ?',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
            'Voulez-vous supprimer "${filiere.nom}" ?\nCette action est irréversible.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Annuler', style: TextStyle(color: Colors.grey[600]))),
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
      await AdminService.deleteFiliere(filiere.id);
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showDialog(),
        backgroundColor: kPrimary,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _ErrorView(message: _error!, onRetry: _load)
              : _filieres.isEmpty
                  ? const Center(child: Text('Aucune filière'))
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _filieres.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final f = _filieres[index];
                        return _FiliereCard(
                          filiere: f,
                          onEdit: () => _showDialog(existing: f),
                          onDelete: () => _delete(f),
                        );
                      },
                    ),
    );
  }
}

class _FiliereCard extends StatelessWidget {
  final Filiere filiere;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _FiliereCard({
    required this.filiere,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
                color: kPrimary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.school_outlined,
                color: kPrimary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(filiere.nom,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600)),
                if (filiere.description != null &&
                    filiere.description!.isNotEmpty)
                  Text(filiere.description!,
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey[500]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20),
            color: kSecondary,
            onPressed: onEdit,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 20),
            color: Colors.red,
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline_rounded, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 12),
          Text(message, style: TextStyle(color: Colors.grey[500])),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Réessayer'),
            style: ElevatedButton.styleFrom(backgroundColor: kPrimary),
          ),
        ],
      ),
    );
  }
}
