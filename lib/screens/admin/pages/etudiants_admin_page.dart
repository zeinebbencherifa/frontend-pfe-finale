import 'package:flutter/material.dart';
import '../../../constants.dart';
import '../../../models/etudiant_stats.dart';
import '../../../services/admin_service.dart';

class EtudiantsAdminPage extends StatefulWidget {
  const EtudiantsAdminPage({super.key});

  @override
  State<EtudiantsAdminPage> createState() => _EtudiantsAdminPageState();
}

class _EtudiantsAdminPageState extends State<EtudiantsAdminPage> {
  List<EtudiantStats> _tous       = [];
  List<EtudiantStats> _filtres    = [];
  bool   _isLoading = true;
  final  _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _searchCtrl.addListener(_filtrer);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final list = await AdminService.getEtudiants();
      if (mounted) {
        setState(() {
          _tous      = list;
          _filtres   = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _filtrer() {
    final q = _searchCtrl.text.toLowerCase();
    setState(() {
      _filtres = q.isEmpty
          ? _tous
          : _tous.where((e) {
              final n = e.nomComplet.toLowerCase();
              final f = e.filiere.toLowerCase();
              final em = (e.email ?? '').toLowerCase();
              return n.contains(q) || f.contains(q) || em.contains(q);
            }).toList();
    });
  }

  void _showDetail(EtudiantStats e) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _EtudiantDetailSheet(etudiant: e),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Barre de recherche ──────────────────────────
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'Rechercher un étudiant…',
              hintStyle: TextStyle(color: Colors.grey[400]),
              prefixIcon: const Icon(Icons.search_rounded, color: Colors.grey),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded,
                          color: Colors.grey),
                      onPressed: () {
                        _searchCtrl.clear();
                        _filtrer();
                      },
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFFF5F5F5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
            ),
          ),
        ),

        // ── Liste ───────────────────────────────────────
        Expanded(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: kPrimary))
              : RefreshIndicator(
                  color: kPrimary,
                  onRefresh: _load,
                  child: _filtres.isEmpty
                      ? const Center(
                          child: Text('Aucun étudiant trouvé',
                              style: TextStyle(color: Colors.grey)))
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          physics:
                              const AlwaysScrollableScrollPhysics(),
                          itemCount: _filtres.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final e = _filtres[index];
                            return _EtudiantCard(
                              etudiant: e,
                              onTap: () => _showDetail(e),
                            );
                          },
                        ),
                ),
        ),
      ],
    );
  }
}

// ── Card étudiant ──────────────────────────────────────────────
class _EtudiantCard extends StatelessWidget {
  final EtudiantStats etudiant;
  final VoidCallback  onTap;

  const _EtudiantCard({required this.etudiant, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final total = etudiant.totalDocs;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2))
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: kPrimary.withOpacity(0.15),
              child: Text(
                etudiant.initiales,
                style: const TextStyle(
                    color: kPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 15),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    etudiant.nomComplet.isNotEmpty
                        ? etudiant.nomComplet
                        : etudiant.nom,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(Icons.school_outlined,
                          size: 12, color: Colors.grey[500]),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          etudiant.filiere,
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey[500]),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (etudiant.email != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      etudiant.email!,
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey[400]),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: total > 0
                    ? kPrimary.withOpacity(0.1)
                    : Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$total doc${total > 1 ? 's' : ''}',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: total > 0 ? kPrimary : Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Bottom sheet détail ─────────────────────────────────────────
class _EtudiantDetailSheet extends StatelessWidget {
  final EtudiantStats etudiant;
  const _EtudiantDetailSheet({required this.etudiant});

  @override
  Widget build(BuildContext context) {
    final total = etudiant.totalDocs;
    final maxDocs =
        etudiant.matieres.isEmpty ? 1 : etudiant.matieres.map((m) => m.nbDocs).reduce((a, b) => a > b ? a : b);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.55,
      maxChildSize: 0.92,
      builder: (_, ctrl) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Poignée
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),

            // En-tête
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: kPrimary.withOpacity(0.15),
                  child: Text(
                    etudiant.initiales,
                    style: const TextStyle(
                        color: kPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 22),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        etudiant.nomComplet.isNotEmpty
                            ? etudiant.nomComplet
                            : etudiant.nom,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(etudiant.filiere,
                          style: TextStyle(
                              color: Colors.grey[600], fontSize: 13)),
                      if (etudiant.email != null)
                        Text(etudiant.email!,
                            style: TextStyle(
                                color: Colors.grey[500], fontSize: 12)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: kPrimary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$total doc${total > 1 ? 's' : ''}',
                    style: const TextStyle(
                        color: kPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            const Text(
              'Documents par matière',
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            // Liste matières
            Expanded(
              child: etudiant.matieres.isEmpty
                  ? Center(
                      child: Text(
                        'Aucun document importé',
                        style: TextStyle(color: Colors.grey[500]),
                      ),
                    )
                  : ListView.separated(
                      controller: ctrl,
                      itemCount: etudiant.matieres.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final m = etudiant.matieres[i];
                        final progress = maxDocs > 0
                            ? m.nbDocs / maxDocs
                            : 0.0;
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F6FA),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      m.matiere,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13),
                                    ),
                                  ),
                                  if (m.semestre != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: kPrimary.withOpacity(0.1),
                                        borderRadius:
                                            BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        m.semestre!,
                                        style: const TextStyle(
                                            color: kPrimary,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: m.nbDocs > 0
                                          ? kPrimary.withOpacity(0.1)
                                          : Colors.red.withOpacity(0.1),
                                      borderRadius:
                                          BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      m.nbDocs > 0
                                          ? '${m.nbDocs} doc${m.nbDocs > 1 ? 's' : ''}'
                                          : 'Aucun cours',
                                      style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: m.nbDocs > 0
                                              ? kPrimary
                                              : Colors.red),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: progress.toDouble(),
                                  backgroundColor:
                                      Colors.grey.withOpacity(0.15),
                                  valueColor:
                                      AlwaysStoppedAnimation<Color>(
                                          m.nbDocs > 0
                                              ? kPrimary
                                              : Colors.grey),
                                  minHeight: 6,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
