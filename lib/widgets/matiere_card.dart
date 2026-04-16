import 'package:flutter/material.dart';
import '../constants.dart';
import '../models/matiere.dart';
import '../models/etudiant_stats.dart';

class MatiereCard extends StatelessWidget {
  final Matiere matiere;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const MatiereCard({
    super.key,
    required this.matiere,
    this.onEdit,
    this.onDelete,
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
              offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: kPrimary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.book_outlined, color: kPrimary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  matiere.nom,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1A2E)),
                ),
                if (matiere.semestre != null && matiere.semestre!.isNotEmpty)
                  Text(
                    matiere.semestre!,
                    style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                  ),
              ],
            ),
          ),
          if (onEdit != null)
            IconButton(
              icon: const Icon(Icons.edit_outlined, size: 20),
              color: kSecondary,
              onPressed: onEdit,
            ),
          if (onDelete != null)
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

// ── Chip de matière avec nombre de documents ──────────────────
class MatiereStatsChip extends StatelessWidget {
  final MatiereStats stats;

  const MatiereStatsChip({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 6, bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: kPrimary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kPrimary.withOpacity(0.3)),
      ),
      child: Text(
        '${stats.matiere} · ${stats.nbDocs} doc${stats.nbDocs > 1 ? 's' : ''}',
        style: const TextStyle(
            fontSize: 12, color: kPrimary, fontWeight: FontWeight.w500),
      ),
    );
  }
}
