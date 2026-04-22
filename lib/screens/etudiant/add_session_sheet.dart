// lib/screens/etudiant/add_session_sheet.dart

import 'package:flutter/material.dart';
import '../../constants.dart';
import '../../core/storage.dart';
import '../../models/matiere.dart';
import '../../models/study_session.dart';
import '../../services/admin_service.dart';
import '../../services/planner_service.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  ADD SESSION SHEET — ajouter une session manuellement
// ══════════════════════════════════════════════════════════════════════════════

class AddSessionSheet extends StatefulWidget {
  final DateTime selectedDay;
  const AddSessionSheet({super.key, required this.selectedDay});

  @override
  State<AddSessionSheet> createState() => _AddSessionSheetState();
}

class _AddSessionSheetState extends State<AddSessionSheet> {

  List<Matiere> _matieres        = [];
  bool          _loadingMatieres = true;

  int?      _selectedMatiereId;
  String    _heureDebut = '09:00';
  double    _dureeMin   = 60;
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    _date = widget.selectedDay;
    _loadMatieres();
  }

  Future<void> _loadMatieres() async {
    try {
      final filiereId = await AppStorage.getFiliereId();
      if (filiereId == null || filiereId == 0) return;
      final matieres = await AdminService.getMatieresByFiliere(filiereId);
      if (mounted) setState(() {
        _matieres        = matieres;
        _loadingMatieres = false;
      });
    } catch (e) {
      if (mounted) setState(() => _loadingMatieres = false);
    }
  }

  String get _heureFin {
    final parts    = _heureDebut.split(':');
    final total    = int.parse(parts[0]) * 60 + int.parse(parts[1]) + _dureeMin.toInt();
    return '${(total ~/ 60).toString().padLeft(2, '0')}:${(total % 60).toString().padLeft(2, '0')}';
  }

  String get _dureeLabel {
    final min = _dureeMin.toInt();
    if (min < 60) return '${min}min';
    final h = min ~/ 60;
    final m = min % 60;
    return m == 0 ? '${h}h' : '${h}h${m.toString().padLeft(2, '0')}';
  }

  String _formatDate(DateTime d) {
    const mois = ['jan','fév','mar','avr','mai','juin',
      'juil','août','sep','oct','nov','déc'];
    return '${d.day} ${mois[d.month - 1]} ${d.year}';
  }

  Future<void> _pickHeure() async {
    final parts  = _heureDebut.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
          hour: int.parse(parts[0]), minute: int.parse(parts[1])),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
            colorScheme: const ColorScheme.light(primary: kPrimary)),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _heureDebut =
      '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 180)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
            colorScheme: const ColorScheme.light(primary: kPrimary)),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20, right: 20, top: 12,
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

          const Text('Ajouter une session',
              style: TextStyle(fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E))),
          const SizedBox(height: 16),

          // Sélection matière
          const _Label('Matière'),
          const SizedBox(height: 8),
          _loadingMatieres
              ? const Center(child: SizedBox(height: 20, width: 20,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: kPrimary)))
              : Wrap(
            spacing: 8, runSpacing: 8,
            children: _matieres.map((m) {
              final sel = _selectedMatiereId == m.id;
              final c   = kPrimary; // couleur par défaut — pas de couleur dans Matiere
              return GestureDetector(
                onTap: () => setState(() => _selectedMatiereId = m.id),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: sel ? c.withOpacity(0.1) : Colors.grey[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: sel ? c : Colors.grey[200]!,
                        width: sel ? 1.5 : 1),
                  ),
                  child: Text(m.nom,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: sel ? c : Colors.grey[600])),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          // Date
          const _Label('Date'),
          const SizedBox(height: 8),
          _TapRow(
              icon: Icons.calendar_today_rounded,
              label: _formatDate(_date),
              onTap: _pickDate),
          const SizedBox(height: 14),

          // Heure début / fin
          Row(children: [
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Label('Début'),
                const SizedBox(height: 8),
                _TapRow(
                    icon: Icons.access_time_rounded,
                    label: _heureDebut,
                    onTap: _pickHeure),
              ],
            )),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Label('Fin (calculée)'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey[200]!),
                  ),
                  child: Text(_heureFin,
                      style: TextStyle(
                          fontSize: 13, color: Colors.grey[400])),
                ),
              ],
            )),
          ]),
          const SizedBox(height: 14),

          // Durée slider
          Row(children: [
            const _Label('Durée'),
            const Spacer(),
            Text(_dureeLabel,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: kPrimary)),
          ]),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor:   kPrimary,
              inactiveTrackColor: Colors.grey[200],
              thumbColor:         kPrimary,
              overlayColor:       kPrimary.withOpacity(0.1),
              trackHeight:        4,
              thumbShape: const RoundSliderThumbShape(
                  enabledThumbRadius: 8),
            ),
            child: Slider(
              value: _dureeMin,
              min: 15, max: 240, divisions: 15,
              onChanged: (v) => setState(() => _dureeMin = v),
            ),
          ),
          const SizedBox(height: 20),

          // Bouton
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _selectedMatiereId != null
                  ? () => _ajouter()
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimary,
                foregroundColor: Colors.white,
                padding:
                const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
                disabledBackgroundColor: Colors.grey[200],
              ),
              child: const Text('Ajouter la session',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _ajouter() async {
    if (_selectedMatiereId == null) return;
    final matiere = _matieres.firstWhere((m) => m.id == _selectedMatiereId);
    try {
      final session = await PlannerService.addManualSession(StudySession(
        subjectId:   matiere.id,
        subjectName: matiere.nom,
        color:       '#1D9E75',
        date:        _date,
        startTime:   _heureDebut,
        durationMin: _dureeMin.toInt(),
        priority:    'medium',
        completed:   false,
        manual:      true,
      ));
      if (mounted) Navigator.pop(context, session);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Erreur : $e'),
          backgroundColor: Colors.red,
        ));
      }
    }
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  ADD ECHEANCE SHEET — ajouter un examen / devoir
// ══════════════════════════════════════════════════════════════════════════════

class AddEcheanceSheet extends StatefulWidget {
  const AddEcheanceSheet({super.key});

  @override
  State<AddEcheanceSheet> createState() => _AddEcheanceSheetState();
}

class _AddEcheanceSheetState extends State<AddEcheanceSheet> {

  final _titreCtrl = TextEditingController();

  List<Matiere> _matieres        = [];
  bool          _loadingMatieres = true;

  int?      _selectedMatiereId;
  DateTime? _date;

  @override
  void initState() {
    super.initState();
    _loadMatieres();
  }

  Future<void> _loadMatieres() async {
    try {
      final filiereId = await AppStorage.getFiliereId();
      if (filiereId == null || filiereId == 0) return;
      final matieres = await AdminService.getMatieresByFiliere(filiereId);
      if (mounted) setState(() {
        _matieres        = matieres;
        _loadingMatieres = false;
      });
    } catch (e) {
      if (mounted) setState(() => _loadingMatieres = false);
    }
  }

  bool get _isUrgente =>
      _date != null &&
          _date!.difference(DateTime.now()).inDays <= 7;

  bool get _isValid =>
      _selectedMatiereId != null &&
          _titreCtrl.text.trim().isNotEmpty &&
          _date != null;

  String _formatDate(DateTime d) {
    const mois = ['janvier','février','mars','avril','mai','juin',
      'juillet','août','septembre','octobre','novembre','décembre'];
    return '${d.day} ${mois[d.month - 1]} ${d.year}';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
            colorScheme: const ColorScheme.light(primary: kPrimary)),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  void dispose() {
    _titreCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20, right: 20, top: 12,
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

          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: const Color(0xFFFCEBEB),
                  borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.event_rounded,
                  color: Color(0xFFE24B4A), size: 18),
            ),
            const SizedBox(width: 10),
            const Text('Ajouter un examen',
                style: TextStyle(fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E))),
          ]),
          const SizedBox(height: 16),

          // Matière
          const _Label('Matière concernée'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: _selectedMatiereId,
                hint: Text('Choisir une matière',
                    style: TextStyle(
                        fontSize: 13, color: Colors.grey[400])),
                isExpanded: true,
                items: _loadingMatieres
                    ? []
                    : _matieres
                    .map((m) => DropdownMenuItem<int>(
                  value: m.id,
                  child: Text(m.nom,
                      style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF1A1A2E))),
                ))
                    .toList(),
                onChanged: (v) =>
                    setState(() => _selectedMatiereId = v),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Titre
          const _Label('Titre de l\'examen'),
          const SizedBox(height: 8),
          TextField(
            controller: _titreCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'ex: Examen final, DS n°2…',
              hintStyle: TextStyle(
                  fontSize: 13, color: Colors.grey[400]),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                  BorderSide(color: Colors.grey[200]!)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                  BorderSide(color: Colors.grey[200]!)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                  const BorderSide(color: kPrimary)),
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 12),
            ),
          ),
          const SizedBox(height: 14),

          // Date
          const _Label('Date de l\'examen'),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _pickDate,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isUrgente
                      ? const Color(0xFFE24B4A)
                      : Colors.grey[200]!,
                  width: _isUrgente ? 1.5 : 1,
                ),
              ),
              child: Row(children: [
                Icon(Icons.calendar_today_rounded,
                    color: _isUrgente
                        ? const Color(0xFFE24B4A)
                        : kPrimary,
                    size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _date == null
                        ? 'Choisir la date'
                        : _formatDate(_date!),
                    style: TextStyle(
                      fontSize: 13,
                      color: _date == null
                          ? Colors.grey[400]
                          : (_isUrgente
                          ? const Color(0xFFE24B4A)
                          : const Color(0xFF1A1A2E)),
                    ),
                  ),
                ),
                if (_date != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _isUrgente
                          ? const Color(0xFFFCEBEB)
                          : const Color(0xFFE1F5EE),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'J-${_date!.difference(DateTime.now()).inDays}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: _isUrgente
                            ? const Color(0xFFE24B4A)
                            : kPrimary,
                      ),
                    ),
                  ),
              ]),
            ),
          ),

          // Alerte urgence
          if (_isUrgente) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: const Color(0xFFFCEBEB),
                  borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                const Icon(Icons.warning_amber_rounded,
                    color: Color(0xFFE24B4A), size: 16),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Examen dans moins de 7 jours — ton planning sera régénéré immédiatement.',
                    style: TextStyle(
                        fontSize: 11, color: Color(0xFFE24B4A)),
                  ),
                ),
              ]),
            ),
          ],

          const SizedBox(height: 20),

          // Bouton
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isValid ? () => _ajouter() : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _isUrgente
                    ? const Color(0xFFE24B4A)
                    : kPrimary,
                foregroundColor: Colors.white,
                padding:
                const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
                disabledBackgroundColor: Colors.grey[200],
              ),
              child: Text(
                _isUrgente
                    ? 'Ajouter & régénérer maintenant'
                    : 'Ajouter la date limite',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _ajouter() async {
    if (!_isValid) return;
    final matiere = _matieres.firstWhere((m) => m.id == _selectedMatiereId);
    try {
      final result = await PlannerService.addDeadline(DeadlineInput(
        subjectId:   matiere.id,
        subjectName: matiere.nom,
        title:       _titreCtrl.text.trim(),
        date:        _date!,
      ));
      if (mounted) Navigator.pop(context, result);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Erreur : $e'),
          backgroundColor: Colors.red,
        ));
      }
    }
  }
}

// ── Widgets partagés ──────────────────────────────────────────────────────────

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFF1A1A2E)));
}

class _TapRow extends StatelessWidget {
  final IconData     icon;
  final String       label;
  final VoidCallback onTap;
  const _TapRow(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(children: [
        Icon(icon, color: kPrimary, size: 16),
        const SizedBox(width: 8),
        Text(label,
            style: const TextStyle(
                fontSize: 13, color: Color(0xFF1A1A2E))),
      ]),
    ),
  );
}