// lib/screens/etudiant/reevaluation_dialog.dart

import 'package:flutter/material.dart';
import '../../constants.dart';
import '../../models/study_session.dart';
import '../../services/planner_service.dart';
import 'planner_form_screen.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  REEVALUATION DIALOG
//  - "Régénérer" → revalue directement avec les mêmes préférences (via API)
//  - "Modifier"  → ouvre PlannerFormScreen pour changer les préférences
// ══════════════════════════════════════════════════════════════════════════════

class ReevaluationDialog extends StatefulWidget {
  final VoidCallback? onReEvaluated;
  const ReevaluationDialog({super.key, this.onReEvaluated});

  @override
  State<ReevaluationDialog> createState() => _ReevaluationDialogState();
}

class _ReevaluationDialogState extends State<ReevaluationDialog> {

  bool _isLoading = false;

  // Réévaluation directe — utilise les deadlines déjà en base
  Future<void> _reevaluerDirectement() async {
    setState(() => _isLoading = true);
    try {
      // On envoie un input minimal : le backend récupère les deadlines
      // existantes et les scores quiz automatiquement
      await PlannerService.reEvaluate(PlannerInput(
        subjects:     [],   // backend enrichit depuis les sessions existantes
        deadlines:    [],   // backend récupère les deadlines en base
        goal:         'revise',
        availability: {},   // backend garde les dispo précédentes
      ));

      if (!mounted) return;
      Navigator.pop(context);
      widget.onReEvaluated?.call();

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Planning réévalué !'),
        backgroundColor: kPrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // En-tête
            Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: kPrimary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.refresh_rounded,
                    color: kPrimary, size: 20),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Réévaluer le planning',
                        style: TextStyle(fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1A1A2E))),
                    Text('Choisir comment mettre à jour',
                        style: TextStyle(fontSize: 11, color: Colors.grey)),
                  ],
                ),
              ),
            ]),
            const SizedBox(height: 16),

            // Option 1 — Régénérer directement
            _OptionCard(
              icon:      Icons.auto_awesome_rounded,
              iconColor: kPrimary,
              iconBg:    const Color(0xFFE1F5EE),
              title:     'Régénérer maintenant',
              subtitle:  'Même préférences, scores quiz mis à jour',
              onTap:     _isLoading ? null : _reevaluerDirectement,
              isLoading: _isLoading,
            ),
            const SizedBox(height: 8),

            // Option 2 — Modifier les préférences
            _OptionCard(
              icon:      Icons.tune_rounded,
              iconColor: const Color(0xFFBA7517),
              iconBg:    const Color(0xFFFAEEDA),
              title:     'Modifier les préférences',
              subtitle:  'Changer matières, disponibilité, échéances…',
              onTap:     _isLoading ? null : () async {
                Navigator.pop(context);
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                    const PlannerFormScreen(isReevaluation: true),
                  ),
                );
                if (result == true) widget.onReEvaluated?.call();
              },
            ),
            const SizedBox(height: 14),

            // Info
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: kPrimary.withOpacity(0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(children: [
                Icon(Icons.info_outline_rounded,
                    color: kPrimary, size: 14),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Le planning actuel sera remplacé par le nouveau '
                        'généré par l\'IA.',
                    style: TextStyle(fontSize: 11,
                        color: kPrimary, height: 1.4),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 14),

            // Annuler
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed:
                _isLoading ? null : () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF1A1A2E),
                  side: BorderSide(color: Colors.grey[300]!),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Annuler'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  OPTION CARD
// ══════════════════════════════════════════════════════════════════════════════

class _OptionCard extends StatelessWidget {
  final IconData   icon;
  final Color      iconColor, iconBg;
  final String     title, subtitle;
  final VoidCallback? onTap;
  final bool       isLoading;

  const _OptionCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: onTap == null ? Colors.grey[50] : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10)),
            child: isLoading
                ? const Padding(
                padding: EdgeInsets.all(10),
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: kPrimary))
                : Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: onTap == null
                      ? Colors.grey[400]
                      : const Color(0xFF1A1A2E))),
              Text(subtitle, style: TextStyle(
                  fontSize: 11, color: Colors.grey[500])),
            ],
          )),
          Icon(Icons.chevron_right_rounded,
              color: Colors.grey[300], size: 18),
        ]),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  URGENT EXAM DIALOG
// ══════════════════════════════════════════════════════════════════════════════

class UrgentExamDialog extends StatelessWidget {
  final String   subjectName;
  final String   examTitle;
  final DateTime examDate;

  const UrgentExamDialog({
    super.key,
    required this.subjectName,
    required this.examTitle,
    required this.examDate,
  });

  int get _daysLeft => examDate.difference(DateTime.now()).inDays;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64, height: 64,
              decoration: const BoxDecoration(
                  color: Color(0xFFFCEBEB), shape: BoxShape.circle),
              child: const Icon(Icons.warning_amber_rounded,
                  color: Color(0xFFE24B4A), size: 32),
            ),
            const SizedBox(height: 16),
            const Text('Examen urgent détecté !',
                style: TextStyle(fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E))),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFCEBEB).withOpacity(0.5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF09595)),
              ),
              child: Row(children: [
                const Icon(Icons.event_rounded,
                    color: Color(0xFFE24B4A), size: 16),
                const SizedBox(width: 8),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(examTitle, style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A2E))),
                    Text(subjectName,
                        style: TextStyle(fontSize: 11,
                            color: Colors.grey[600])),
                  ],
                )),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                      color: const Color(0xFFE24B4A),
                      borderRadius: BorderRadius.circular(20)),
                  child: Text('J-$_daysLeft',
                      style: const TextStyle(fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            Text(
              'Veux-tu régénérer ton planning pour prioriser '
                  'cet examen sur les $_daysLeft prochains jours ?',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12,
                  color: Colors.grey[600], height: 1.5),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE24B4A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text('Régénérer maintenant',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('Garder le planning actuel',
                  style: TextStyle(fontSize: 13,
                      color: Colors.grey[500])),
            ),
          ],
        ),
      ),
    );
  }
}