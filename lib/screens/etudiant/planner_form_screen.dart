// lib/screens/etudiant/planner_form_screen.dart

import 'package:flutter/material.dart';
import '../../constants.dart';
import '../../core/storage.dart';
import '../../models/matiere.dart';
import '../../models/study_session.dart';
import '../../services/admin_service.dart';
import '../../services/planner_service.dart';
import 'add_session_sheet.dart';

class PlannerFormScreen extends StatefulWidget {
  final bool isReevaluation;
  const PlannerFormScreen({super.key, this.isReevaluation = false});

  @override
  State<PlannerFormScreen> createState() => _PlannerFormScreenState();
}

class _PlannerFormScreenState extends State<PlannerFormScreen> {

  // ── Matières chargées depuis l'API ────────────────────────────────────────
  // Format: {id, name} — à charger depuis /api/admin/filieres/{id}/matieres
  // Pour l'instant on garde une liste vide + chargement dans initState
  List<Matiere> _matieres = [];
  bool _loadingMatieres = true;
  String? _errorMatieres;

  // ── State formulaire ──────────────────────────────────────────────────────
  final Set<int>         _selectedIds = {};
  final Map<int, String> _levels      = {};  // subjectId → 'easy'|'medium'|'hard'
  final List<DeadlineInput> _deadlines = [];
  String                 _goal        = 'exam';
  final List<_DispoJour> _dispo       = [
    _DispoJour('Monday',    2),
    _DispoJour('Tuesday',   2),
    _DispoJour('Wednesday', 3),
    _DispoJour('Thursday',  2),
    _DispoJour('Friday',    1),
    _DispoJour('Saturday',  4),
    _DispoJour('Sunday',    0),
  ];

  // Labels français pour affichage
  final Map<String, String> _jourLabels = {
    'Monday':    'Lundi',
    'Tuesday':   'Mardi',
    'Wednesday': 'Mercredi',
    'Thursday':  'Jeudi',
    'Friday':    'Vendredi',
    'Saturday':  'Samedi',
    'Sunday':    'Dimanche',
  };

  int  _step         = 0;
  bool _isGenerating = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMatieres();
  }

  Future<void> _loadMatieres() async {
    setState(() { _loadingMatieres = true; _errorMatieres = null; });
    try {
      final filiereId = await AppStorage.getFiliereId();
      if (filiereId == null || filiereId == 0) {
        setState(() {
          _loadingMatieres = false;
          _errorMatieres   = 'Aucune filière associée à votre compte.';
        });
        return;
      }
      final matieres = await AdminService.getMatieresByFiliere(filiereId);
      if (mounted) {
        setState(() {
          _matieres        = matieres;
          _loadingMatieres = false;
        });
      }
    } catch (e) {
      print('[PlannerForm] erreur chargement matières : $e');
      if (mounted) {
        setState(() {
          _loadingMatieres = false;
          _errorMatieres   = 'Impossible de charger les matières.';
        });
      }
    }
  }

  // ── Validations ───────────────────────────────────────────────────────────
  bool get _step0Valid => _selectedIds.isNotEmpty;
  bool get _step1Valid => _selectedIds.every(
          (id) => _levels.containsKey(id) && _levels[id]!.isNotEmpty);
  bool get _step2Valid => _deadlines.isNotEmpty;
  bool get _step3Valid => _dispo.any((d) => d.heures > 0);

  bool get _currentStepValid {
    switch (_step) {
      case 0: return _step0Valid;
      case 1: return _step1Valid;
      case 2: return _step2Valid;
      case 3: return _step3Valid;
      default: return false;
    }
  }

  // ── Helpers couleurs ──────────────────────────────────────────────────────
  Color _scoreColor(int? pct) {
    if (pct == null) return Colors.grey;
    if (pct >= 75)   return kPrimary;
    if (pct >= 50)   return const Color(0xFFBA7517);
    return const Color(0xFFE24B4A);
  }

  String _scoreMention(int? pct) {
    if (pct == null) return '';
    if (pct >= 75)   return 'Bon niveau';
    if (pct >= 50)   return 'À améliorer';
    return 'Prioritaire';
  }

  Color _levelColor(String n) {
    switch (n) {
      case 'easy':   return kPrimary;
      case 'medium': return const Color(0xFFBA7517);
      case 'hard':   return const Color(0xFFE24B4A);
      default:       return Colors.grey;
    }
  }

  String _levelLabel(String n) {
    switch (n) {
      case 'easy':   return 'Facile';
      case 'medium': return 'Moyen';
      case 'hard':   return 'Difficile';
      default:       return n;
    }
  }

  String _formatDate(DateTime d) {
    const mois = ['jan','fév','mar','avr','mai','juin',
      'juil','août','sep','oct','nov','déc'];
    return '${d.day} ${mois[d.month - 1]} ${d.year}';
  }

  String _matiereName(int id) {
    final m = _matieres.firstWhere(
            (m) => m.id == id,
        orElse: () => Matiere(id: 0, nom: '', filiereId: 0));
    return m.nom;
  }

  // ── Génération ────────────────────────────────────────────────────────────
  Future<void> _generer() async {
    setState(() { _isGenerating = true; _error = null; });

    try {
      final subjects = _selectedIds.map((id) => SubjectConfig(
        subjectId:   id,
        subjectName: _matiereName(id),
        level:       _levels[id] ?? 'medium',
      )).toList();

      final availability = <String, double>{};
      for (final d in _dispo) {
        availability[d.jour] = d.heures.toDouble();
      }

      final input = PlannerInput(
        subjects:     subjects,
        deadlines:    _deadlines,
        goal:         _goal,
        availability: availability,
      );

      // Réévaluation ou génération initiale
      if (widget.isReevaluation) {
        await PlannerService.reEvaluate(input);
      } else {
        await PlannerService.generateSchedule(input);
      }

      if (!mounted) return;
      Navigator.pop(context, true);

    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  // ── Ajouter une échéance ──────────────────────────────────────────────────
  Future<void> _ajouterEcheance() async {
    int?     selectedId;
    String   titre = '';
    DateTime? date;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 12,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 36, height: 4,
                  decoration: BoxDecoration(color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 14),
              const Text('Ajouter une échéance',
                  style: TextStyle(fontSize: 15,
                      fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
              const SizedBox(height: 16),

              // Matière
              DropdownButtonFormField<int>(
                decoration: _inputDeco('Matière'),
                items: _matieres
                    .where((m) => _selectedIds.contains(m.id))
                    .map((m) => DropdownMenuItem<int>(
                  value: m.id,
                  child: Text(m.nom,
                      style: const TextStyle(fontSize: 13)),
                )).toList(),
                onChanged: (v) => setS(() => selectedId = v),
              ),
              const SizedBox(height: 12),

              // Titre
              TextFormField(
                decoration: _inputDeco('Titre (ex: Examen final)'),
                onChanged: (v) => titre = v,
              ),
              const SizedBox(height: 12),

              // Date
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: DateTime.now().add(const Duration(days: 7)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    builder: (c, child) => Theme(
                      data: Theme.of(c).copyWith(
                          colorScheme: const ColorScheme.light(
                              primary: kPrimary)),
                      child: child!,
                    ),
                  );
                  if (picked != null) setS(() => date = picked);
                },
                child: Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(children: [
                    const Icon(Icons.calendar_today_rounded,
                        color: kPrimary, size: 17),
                    const SizedBox(width: 8),
                    Text(
                      date == null
                          ? 'Choisir la date'
                          : _formatDate(date!),
                      style: TextStyle(
                          fontSize: 13,
                          color: date == null
                              ? Colors.grey[400]
                              : const Color(0xFF1A1A2E)),
                    ),
                    if (date != null) ...[
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: date!.difference(DateTime.now()).inDays <= 7
                              ? const Color(0xFFFCEBEB)
                              : const Color(0xFFE1F5EE),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'J-${date!.difference(DateTime.now()).inDays}',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: date!.difference(DateTime.now()).inDays <= 7
                                ? const Color(0xFFE24B4A)
                                : kPrimary,
                          ),
                        ),
                      ),
                    ],
                  ]),
                ),
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: selectedId != null &&
                      titre.isNotEmpty &&
                      date != null
                      ? () {
                    Navigator.pop(ctx);
                    setState(() => _deadlines.add(DeadlineInput(
                      subjectId:   selectedId!,
                      subjectName: _matiereName(selectedId!),
                      title:       titre,
                      date:        date!,
                    )));
                  }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                    disabledBackgroundColor: Colors.grey[200],
                  ),
                  child: const Text('Ajouter',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDeco(String label) => InputDecoration(
    labelText: label,
    labelStyle: TextStyle(fontSize: 13, color: Colors.grey[400]),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kPrimary)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  );

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: kPrimary, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
            widget.isReevaluation ? 'Réévaluer mon planning' : 'Créer mon planning',
            style: const TextStyle(fontWeight: FontWeight.bold,
                fontSize: 15, color: Color(0xFF1A1A2E))),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: Row(
            children: List.generate(4, (i) => Expanded(
              child: Container(
                height: 3,
                margin: EdgeInsets.only(
                    left: i == 0 ? 0 : 2, right: i == 3 ? 0 : 2),
                decoration: BoxDecoration(
                  color: i <= _step ? kPrimary : Colors.grey[200],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            )),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                      begin: const Offset(0.04, 0), end: Offset.zero)
                      .animate(CurvedAnimation(
                      parent: anim, curve: Curves.easeOut)),
                  child: child,
                ),
              ),
              child: KeyedSubtree(
                key: ValueKey(_step),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: _buildStep(),
                ),
              ),
            ),
          ),
          if (_error != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: const Color(0xFFFCEBEB),
              child: Row(children: [
                const Icon(Icons.error_outline_rounded,
                    color: Color(0xFFE24B4A), size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text(_error!,
                    style: const TextStyle(
                        fontSize: 11, color: Color(0xFFE24B4A)))),
              ]),
            ),
          _buildBottomBar(),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10, offset: const Offset(0, -2))],
      ),
      child: Row(children: [
        if (_step > 0) ...[
          Expanded(
            child: OutlinedButton(
              onPressed: () => setState(() => _step--),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF1A1A2E),
                side: BorderSide(color: Colors.grey[300]!),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Retour'),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          flex: 2,
          child: ElevatedButton(
            onPressed: _currentStepValid
                ? (_step < 3
                ? () => setState(() => _step++)
                : _generer)
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: kPrimary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 0,
              disabledBackgroundColor: Colors.grey[200],
              disabledForegroundColor: Colors.grey[400],
            ),
            child: _isGenerating
                ? const SizedBox(width: 20, height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
                : Text(
                _step < 3
                    ? 'Suivant'
                    : (widget.isReevaluation
                    ? 'Réévaluer mon planning'
                    : 'Générer mon planning'),
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ),
      ]),
    );
  }

  Widget _buildStep() {
    if (_loadingMatieres) {
      return const Center(
          child: CircularProgressIndicator(color: kPrimary));
    }
    if (_errorMatieres != null) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.error_outline_rounded,
            color: Colors.grey[400], size: 40),
        const SizedBox(height: 12),
        Text(_errorMatieres!,
            style: TextStyle(fontSize: 13, color: Colors.grey[500]),
            textAlign: TextAlign.center),
        const SizedBox(height: 16),
        TextButton.icon(
          onPressed: _loadMatieres,
          icon: const Icon(Icons.refresh_rounded, color: kPrimary),
          label: const Text('Réessayer',
              style: TextStyle(color: kPrimary)),
        ),
      ]));
    }
    switch (_step) {
      case 0: return _buildStep0();
      case 1: return _buildStep1();
      case 2: return _buildStep2();
      case 3: return _buildStep3();
      default: return const SizedBox();
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  ÉTAPE 0 — matières
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildStep0() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _StepHeader(step: '1 / 4', title: 'Tes matières',
          subtitle: 'Sélectionne les matières à inclure dans ton planning',
          icon: Icons.menu_book_rounded),
      const SizedBox(height: 20),

      ..._matieres.map((m) {
        final id  = m.id;
        final sel = _selectedIds.contains(id);
        return GestureDetector(
          onTap: () => setState(() {
            if (sel) { _selectedIds.remove(id); _levels.remove(id); }
            else       _selectedIds.add(id);
          }),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: sel ? kPrimary.withOpacity(0.06) : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: sel ? kPrimary : Colors.grey[200]!,
                  width: sel ? 1.5 : 1),
            ),
            child: Row(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 22, height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: sel ? kPrimary : Colors.transparent,
                  border: Border.all(
                      color: sel ? kPrimary : Colors.grey[300]!, width: 2),
                ),
                child: sel
                    ? const Icon(Icons.check_rounded,
                    color: Colors.white, size: 13)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.nom, style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600,
                      color: sel ? const Color(0xFF1A1A2E) : Colors.grey[700])),
                  if (m.semestre != null && m.semestre!.isNotEmpty)
                    Text(m.semestre!, style: TextStyle(
                        fontSize: 10, color: Colors.grey[400])),
                ],
              )),
            ]),
          ),
        );
      }),

      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: kPrimary.withOpacity(0.06),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(children: [
          const Icon(Icons.info_outline_rounded, color: kPrimary, size: 15),
          const SizedBox(width: 8),
          Expanded(child: Text(
            'Les scores quiz seront récupérés automatiquement '
                'depuis ton historique pour ajuster les priorités.',
            style: TextStyle(fontSize: 11, color: Colors.grey[600]),
          )),
        ]),
      ),
    ]);
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  ÉTAPE 1 — niveau
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildStep1() {
    final selected = _matieres
        .where((m) => _selectedIds.contains(m.id))
        .toList();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _StepHeader(step: '2 / 4', title: 'Ton niveau',
          subtitle: 'Comment tu te sens dans chaque matière ?',
          icon: Icons.bar_chart_rounded),
      const SizedBox(height: 20),

      ...selected.map((m) {
        final id     = m.id;
        final niveau = _levels[id] ?? '';
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(m.nom, style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600,
                color: Color(0xFF1A1A2E))),
            const SizedBox(height: 10),
            Row(children: [
              for (final n in ['easy', 'medium', 'hard']) ...[
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _levels[id] = n),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: niveau == n
                            ? _levelColor(n).withOpacity(0.1)
                            : Colors.grey[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: niveau == n
                              ? _levelColor(n)
                              : Colors.grey[200]!,
                          width: niveau == n ? 1.5 : 1,
                        ),
                      ),
                      child: Text(_levelLabel(n),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: niveau == n
                                ? _levelColor(n)
                                : Colors.grey[400],
                          )),
                    ),
                  ),
                ),
                if (n != 'hard') const SizedBox(width: 6),
              ],
            ]),
          ]),
        );
      }),
    ]);
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  ÉTAPE 2 — échéances + objectif
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildStep2() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _StepHeader(step: '3 / 4', title: 'Échéances & Objectif',
          subtitle: 'Ajoute tes examens et définis ton objectif',
          icon: Icons.event_rounded),
      const SizedBox(height: 20),

      // Objectif
      const Text('Ton objectif',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
              color: Color(0xFF1A1A2E))),
      const SizedBox(height: 10),
      Row(children: [
        for (final obj in [
          ('exam',   'Réussir examen',  Icons.emoji_events_rounded),
          ('revise', 'Tout réviser',    Icons.auto_stories_rounded),
          ('catch',  'Rattraper',       Icons.trending_up_rounded),
        ]) ...[
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _goal = obj.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                decoration: BoxDecoration(
                  color: _goal == obj.$1
                      ? const Color(0xFF1A1A2E).withOpacity(0.06)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _goal == obj.$1
                        ? const Color(0xFF1A1A2E)
                        : Colors.grey[200]!,
                    width: _goal == obj.$1 ? 1.5 : 1,
                  ),
                ),
                child: Column(children: [
                  Icon(obj.$3,
                      color: _goal == obj.$1
                          ? const Color(0xFF1A1A2E)
                          : Colors.grey[400],
                      size: 22),
                  const SizedBox(height: 6),
                  Text(obj.$2, textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: _goal == obj.$1
                              ? const Color(0xFF1A1A2E)
                              : Colors.grey[500])),
                ]),
              ),
            ),
          ),
          if (obj.$1 != 'catch') const SizedBox(width: 8),
        ],
      ]),
      const SizedBox(height: 22),

      // Échéances
      Row(children: [
        const Text('Échéances', style: TextStyle(fontSize: 12,
            fontWeight: FontWeight.w600, color: Color(0xFF1A1A2E))),
        const Spacer(),
        GestureDetector(
          onTap: _ajouterEcheance,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
                color: kPrimary, borderRadius: BorderRadius.circular(8)),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.add_rounded, color: Colors.white, size: 14),
              SizedBox(width: 4),
              Text('Ajouter', style: TextStyle(color: Colors.white,
                  fontSize: 11, fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      ]),
      const SizedBox(height: 10),

      if (_deadlines.isEmpty)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: Center(child: Column(children: [
            Icon(Icons.event_available_rounded,
                color: Colors.grey[300], size: 36),
            const SizedBox(height: 8),
            Text('Aucune échéance ajoutée',
                style: TextStyle(fontSize: 12, color: Colors.grey[400])),
          ])),
        )
      else
        ..._deadlines.asMap().entries.map((e) {
          final idx = e.key;
          final dl  = e.value;
          final j   = dl.date.difference(DateTime.now()).inDays;
          final urgent = j <= 7;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[100]!),
            ),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: urgent
                      ? const Color(0xFFFCEBEB)
                      : const Color(0xFFE1F5EE),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.calendar_month_rounded,
                    color: urgent ? const Color(0xFFE24B4A) : kPrimary,
                    size: 15),
              ),
              const SizedBox(width: 10),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(dl.title, style: const TextStyle(fontSize: 12,
                      fontWeight: FontWeight.w600, color: Color(0xFF1A1A2E))),
                  Text('${dl.subjectName}  ·  ${_formatDate(dl.date)}',
                      style: TextStyle(fontSize: 10, color: Colors.grey[500])),
                ],
              )),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: urgent
                      ? const Color(0xFFFCEBEB)
                      : const Color(0xFFE1F5EE),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('J-$j',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
                        color: urgent ? const Color(0xFFE24B4A) : kPrimary)),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () => setState(() => _deadlines.removeAt(idx)),
                child: Icon(Icons.close_rounded,
                    color: Colors.grey[400], size: 16),
              ),
            ]),
          );
        }),
    ]);
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  ÉTAPE 3 — disponibilité
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildStep3() {
    final totalH = _dispo.fold(0.0, (s, d) => s + d.heures);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _StepHeader(step: '4 / 4', title: 'Disponibilité',
          subtitle: 'Combien d\'heures peux-tu étudier chaque jour ?',
          icon: Icons.access_time_rounded),
      const SizedBox(height: 12),

      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: kPrimary.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(children: [
          const Icon(Icons.timer_outlined, color: kPrimary, size: 16),
          const SizedBox(width: 8),
          Text('Total : ${totalH.toStringAsFixed(1)} h / semaine',
              style: const TextStyle(fontSize: 12,
                  fontWeight: FontWeight.w600, color: kPrimary)),
        ]),
      ),
      const SizedBox(height: 14),

      Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Column(
          children: _dispo.asMap().entries.map((e) {
            final idx    = e.key;
            final d      = e.value;
            final isLast = idx == _dispo.length - 1;
            return Column(children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 6),
                child: Row(children: [
                  SizedBox(width: 82,
                      child: Text(_jourLabels[d.jour] ?? d.jour,
                          style: const TextStyle(fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF1A1A2E)))),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor:   kPrimary,
                        inactiveTrackColor: Colors.grey[100],
                        thumbColor:         kPrimary,
                        overlayColor:       kPrimary.withOpacity(0.08),
                        trackHeight:        4,
                        thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 7),
                      ),
                      child: Slider(
                        value: d.heures.toDouble(),
                        min: 0, max: 8, divisions: 16,
                        onChanged: (v) =>
                            setState(() => _dispo[idx].heures = v.toInt()),
                      ),
                    ),
                  ),
                  SizedBox(width: 36,
                      child: Text(
                        d.heures == 0 ? 'Libre' : '${d.heures}h',
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: d.heures == 0
                                ? Colors.grey[300]
                                : kPrimary),
                      )),
                ]),
              ),
              if (!isLast) Divider(height: 1, color: Colors.grey[100]),
            ]);
          }).toList(),
        ),
      ),
    ]);
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  WIDGETS PARTAGÉS
// ══════════════════════════════════════════════════════════════════════════════

class _StepHeader extends StatelessWidget {
  final String   step, title, subtitle;
  final IconData icon;

  const _StepHeader({
    required this.step, required this.title,
    required this.subtitle, required this.icon,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(step, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600,
          color: kPrimary.withOpacity(0.8))),
      const SizedBox(height: 6),
      Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: kPrimary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: kPrimary, size: 18),
        ),
        const SizedBox(width: 10),
        Text(title, style: const TextStyle(fontSize: 20,
            fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
      ]),
      const SizedBox(height: 4),
      Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey[500])),
    ],
  );
}

class _DispoJour {
  final String jour;
  int heures;
  _DispoJour(this.jour, this.heures);
}