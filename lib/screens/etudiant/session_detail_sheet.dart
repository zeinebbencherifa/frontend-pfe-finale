// lib/screens/etudiant/session_detail_sheet.dart

import 'package:flutter/material.dart';
import '../../constants.dart';
import '../../models/study_session.dart';

class SessionDetailSheet extends StatelessWidget {
  final StudySession session;
  const SessionDetailSheet({super.key, required this.session});

  Color get _couleur =>
      Color(int.parse('FF${session.color.replaceAll('#', '')}', radix: 16));

  Color get _priorityColor {
    switch (session.priority) {
      case 'critical': return const Color(0xFFE24B4A);
      case 'high':     return const Color(0xFFEF9F27);
      case 'medium':   return const Color(0xFF378ADD);
      default:         return kPrimary;
    }
  }

  String get _priorityLabel {
    switch (session.priority) {
      case 'critical': return 'Priorité critique';
      case 'high':     return 'Priorité haute';
      case 'medium':   return 'Priorité moyenne';
      default:         return 'Révision légère';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16, right: 16, top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 28,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // Handle
          Center(child: Container(width: 36, height: 4,
              decoration: BoxDecoration(color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 16),

          // Détail session
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _couleur.withOpacity(0.07),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _couleur.withOpacity(0.2)),
            ),
            child: Row(children: [
              Container(width: 4, height: 52,
                  decoration: BoxDecoration(
                      color: _couleur,
                      borderRadius: BorderRadius.circular(2))),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(session.subjectName,
                      style: const TextStyle(fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1A2E))),
                  const SizedBox(height: 3),
                  Text(
                    '${session.startTime} – ${session.endTime}  ·  ${session.durationLabel}',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: _priorityColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(_priorityLabel,
                        style: TextStyle(fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: _priorityColor)),
                  ),
                ],
              )),
            ]),
          ),
          const SizedBox(height: 18),

          const Text('Que veux-tu faire ?',
              style: TextStyle(fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E))),
          const SizedBox(height: 10),

          _ActionItem(
            icon: Icons.check_circle_outline_rounded,
            iconColor: kPrimary,
            iconBg: const Color(0xFFE1F5EE),
            label: session.completed
                ? 'Marquer comme non faite'
                : 'Marquer comme faite',
            sub: session.completed
                ? 'Retirer la coche de cette session'
                : 'Cocher cette session comme complétée',
            onTap: () => Navigator.pop(context, 'done'),
          ),
          const SizedBox(height: 8),

          _ActionItem(
            icon: Icons.calendar_today_rounded,
            iconColor: const Color(0xFFBA7517),
            iconBg: const Color(0xFFFAEEDA),
            label: 'Déplacer',
            sub: 'Changer le jour ou l\'heure',
            onTap: () => Navigator.pop(context, 'move'),
          ),
          const SizedBox(height: 8),

          _ActionItem(
            icon: Icons.timelapse_rounded,
            iconColor: const Color(0xFF534AB7),
            iconBg: const Color(0xFFEEEDFE),
            label: 'Ajuster la durée',
            sub: 'Réduire ou augmenter le temps prévu',
            onTap: () => Navigator.pop(context, 'duration'),
          ),
          const SizedBox(height: 8),

          _ActionItem(
            icon: Icons.delete_outline_rounded,
            iconColor: const Color(0xFFE24B4A),
            iconBg: const Color(0xFFFCEBEB),
            label: 'Supprimer',
            sub: 'Annuler cette session sans régénérer',
            onTap: () => _confirmDelete(context),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Supprimer la session ?',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        content: Text(
          'La session "${session.subjectName}" sera supprimée. '
          'Le reste du planning reste inchangé.',
          style: TextStyle(fontSize: 13, color: Colors.grey[600]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Annuler',
                style: TextStyle(color: Colors.grey[600])),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE24B4A),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      Navigator.pop(context, 'delete');
    }
  }
}

class _ActionItem extends StatelessWidget {
  final IconData icon;
  final Color    iconColor, iconBg;
  final String   label, sub;
  final VoidCallback onTap;

  const _ActionItem({
    required this.icon, required this.iconColor, required this.iconBg,
    required this.label, required this.sub, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[100]!),
        ),
        child: Row(children: [
          Container(width: 34, height: 34,
              decoration: BoxDecoration(
                  color: iconBg, borderRadius: BorderRadius.circular(9)),
              child: Icon(icon, color: iconColor, size: 17)),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 13,
                  fontWeight: FontWeight.w600, color: Color(0xFF1A1A2E))),
              Text(sub, style: TextStyle(fontSize: 11, color: Colors.grey[500])),
            ],
          )),
          Icon(Icons.chevron_right_rounded, color: Colors.grey[300], size: 18),
        ]),
      ),
    );
  }
}
