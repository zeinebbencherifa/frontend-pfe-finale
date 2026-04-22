// lib/screens/etudiant/planner_screen.dart

import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../constants.dart';
import '../../models/study_session.dart';
import '../../services/planner_service.dart';
import 'planner_form_screen.dart';
import 'session_detail_sheet.dart';
import 'add_session_sheet.dart';
import 'reevaluation_dialog.dart';

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {

  DateTime _focusedDay  = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  bool _isLoading   = true;
  bool _hasPlanning = false;

  Map<DateTime, List<StudySession>> _sessions      = {};
  Set<DateTime>                     _deadlineDates = {};
  Map<DateTime, List<Deadline>>     _deadlinesMap  = {};

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  // ── Chargement ────────────────────────────────────────────────────────────

  Future<void> _loadSessions() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        PlannerService.getAllSessions(),
        PlannerService.getDeadlines(),
      ]);

      final list      = results[0] as List<StudySession>;
      final deadlines = results[1] as List<Deadline>;

      final map = <DateTime, List<StudySession>>{};
      for (final s in list) {
        final key = _normalize(s.date);
        map.putIfAbsent(key, () => []).add(s);
      }

      final deadlineDates = <DateTime>{};
      final deadlinesMap  = <DateTime, List<Deadline>>{};
      for (final d in deadlines) {
        final key = _normalize(d.date);
        deadlineDates.add(key);
        deadlinesMap.putIfAbsent(key, () => []).add(d);
      }

      setState(() {
        _sessions      = map;
        _deadlineDates = deadlineDates;
        _deadlinesMap  = deadlinesMap;
        _hasPlanning   = list.isNotEmpty;
        _isLoading     = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      print('[PlannerScreen] Erreur chargement : $e');
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  DateTime _normalize(DateTime d) => DateTime(d.year, d.month, d.day);

  List<StudySession> _sessionsOfDay(DateTime day) =>
      _sessions[_normalize(day)] ?? [];

  List<StudySession> get _sessionsSelected => _sessionsOfDay(_selectedDay);

  List<Deadline> get _deadlinesSelected =>
      _deadlinesMap[_normalize(_selectedDay)] ?? [];

  Color _hexColor(String hex) =>
      Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));

  int get _totalSemaine {
    int count = 0;
    final start = _normalize(_selectedDay)
        .subtract(Duration(days: _selectedDay.weekday - 1));
    for (int i = 0; i < 7; i++) {
      count += _sessionsOfDay(start.add(Duration(days: i))).length;
    }
    return count;
  }

  int get _faitesSemaine {
    int count = 0;
    final start = _normalize(_selectedDay)
        .subtract(Duration(days: _selectedDay.weekday - 1));
    for (int i = 0; i < 7; i++) {
      count += _sessionsOfDay(start.add(Duration(days: i)))
          .where((s) => s.completed)
          .length;
    }
    return count;
  }

  String _formatSemaine() {
    final start = _normalize(_selectedDay)
        .subtract(Duration(days: _selectedDay.weekday - 1));
    final end = start.add(const Duration(days: 6));
    const m = ['jan','fév','mar','avr','mai','juin',
      'juil','août','sep','oct','nov','déc'];
    if (start.month == end.month) {
      return '${start.day} – ${end.day} ${m[end.month - 1]} ${end.year}';
    }
    return '${start.day} ${m[start.month - 1]} – '
        '${end.day} ${m[end.month - 1]} ${end.year}';
  }

  String _formatJour(DateTime d) {
    const j = ['Lundi','Mardi','Mercredi','Jeudi',
      'Vendredi','Samedi','Dimanche'];
    const m = ['janvier','février','mars','avril','mai','juin',
      'juillet','août','septembre','octobre','novembre','décembre'];
    return '${j[d.weekday - 1]} ${d.day} ${m[d.month - 1]}';
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  Future<void> _toggleFaite(StudySession s) async {
    if (s.id == null) return;
    try {
      final updated = await PlannerService.toggleCompleted(s.id!);
      final key = _normalize(s.date);
      setState(() {
        final list = _sessions[key];
        if (list != null) {
          final idx = list.indexWhere((x) => x.id == s.id);
          if (idx != -1) list[idx] = updated;
        }
      });
    } catch (e) {
      print('[PlannerScreen] toggle error : $e');
    }
  }

  Future<void> _supprimerSession(StudySession s) async {
    if (s.id == null) return;
    try {
      await PlannerService.deleteSession(s.id!);
      final key = _normalize(s.date);
      setState(() => _sessions[key]?.removeWhere((x) => x.id == s.id));
    } catch (e) {
      print('[PlannerScreen] delete error : $e');
    }
  }

  Future<void> _ouvrirDetail(StudySession s) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SessionDetailSheet(session: s),
    );
    if (!mounted || result == null) return;
    if (result == 'done')   _toggleFaite(s);
    if (result == 'delete') _supprimerSession(s);
  }

  Future<void> _ouvrirFAB() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _FABSheet(selectedDay: _selectedDay),
    );
    if (!mounted || result == null) return;

    if (result == 'session') {
      final added = await showModalBottomSheet<StudySession>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (_) => AddSessionSheet(selectedDay: _selectedDay),
      );
      if (added != null) {
        final key = _normalize(added.date);
        setState(() {
          _sessions.putIfAbsent(key, () => []).add(added);
          _hasPlanning = true;
        });
      }

    } else if (result == 'examen') {
      final response = await showModalBottomSheet<DeadlineResponse>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (_) => const AddEcheanceSheet(),
      );

      if (!mounted || response == null) return;

      // Ajouter immédiatement en rouge dans le calendrier
      final key = _normalize(response.deadline.date);
      setState(() {
        _deadlineDates.add(key);
        _deadlinesMap.putIfAbsent(key, () => []).add(response.deadline);
      });

      if (response.isUrgent) {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (_) => UrgentExamDialog(
            subjectName: response.deadline.subjectName ?? '',
            examTitle:   response.deadline.title,
            examDate:    response.deadline.date,
          ),
        );
        if (confirm == true && mounted) {
          setState(() => _isLoading = true);
          await _loadSessions();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: const Text('Planning régénéré pour ton examen !'),
              backgroundColor: kPrimary,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ));
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: const Text(
                'Échéance ajoutée · prise en compte lundi prochain'),
            backgroundColor: kPrimary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ));
        }
      }

    } else if (result == 'reevaluer') {
      await showDialog(
        context: context,
        builder: (_) => ReevaluationDialog(onReEvaluated: _loadSessions),
      );
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF5F6FA),
        body: Center(child: CircularProgressIndicator(color: kPrimary)),
      );
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: _buildAppBar(),
      body: _hasPlanning ? _buildBody() : _buildEtatVide(),
      floatingActionButton: _hasPlanning ? _buildFAB() : null,
    );
  }

  PreferredSizeWidget _buildAppBar() => AppBar(
    backgroundColor: Colors.white,
    elevation: 0,
    title: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Mon planning',
            style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Color(0xFF1A1A2E))),
        Text('Semaine du ${_formatSemaine()}',
            style: TextStyle(fontSize: 10, color: Colors.grey[500])),
      ],
    ),
    actions: [
      IconButton(
        icon: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
              color: const Color(0xFFF5F6FA),
              borderRadius: BorderRadius.circular(8)),
          child: const Icon(Icons.refresh_rounded, color: kPrimary, size: 18),
        ),
        onPressed: () => showDialog(
            context: context,
            builder: (_) => ReevaluationDialog(onReEvaluated: _loadSessions)),
        tooltip: 'Réévaluer',
      ),
    ],
  );

  // ── Corps ─────────────────────────────────────────────────────────────────

  Widget _buildBody() {
    return Column(children: [
      Container(
        color: Colors.white,
        child: TableCalendar<StudySession>(
          locale: 'fr_FR',
          firstDay: DateTime(2025, 1, 1),
          lastDay: DateTime(2026, 12, 31),
          focusedDay: _focusedDay,
          selectedDayPredicate: (d) => isSameDay(d, _selectedDay),
          eventLoader: _sessionsOfDay,
          calendarFormat: CalendarFormat.month,
          startingDayOfWeek: StartingDayOfWeek.monday,
          headerStyle: HeaderStyle(
            formatButtonVisible: false,
            titleCentered: true,
            titleTextStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Color(0xFF1A1A2E)),
            leftChevronIcon:  const Icon(Icons.chevron_left_rounded,
                color: Color(0xFF1A1A2E), size: 20),
            rightChevronIcon: const Icon(Icons.chevron_right_rounded,
                color: Color(0xFF1A1A2E), size: 20),
            headerPadding: const EdgeInsets.symmetric(vertical: 6),
          ),
          daysOfWeekStyle: DaysOfWeekStyle(
            weekdayStyle: TextStyle(fontSize: 11,
                fontWeight: FontWeight.w600, color: Colors.grey[500]),
            weekendStyle: TextStyle(fontSize: 11,
                fontWeight: FontWeight.w600, color: Colors.grey[400]),
          ),
          calendarStyle: CalendarStyle(
            outsideDaysVisible: false,
            todayDecoration: const BoxDecoration(
                color: Color(0xFF1A1A2E), shape: BoxShape.circle),
            selectedDecoration: BoxDecoration(
                color: kPrimary.withOpacity(0.15), shape: BoxShape.circle),
            selectedTextStyle: const TextStyle(
                color: kPrimary, fontWeight: FontWeight.bold),
            todayTextStyle: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold),
            defaultTextStyle: const TextStyle(
                fontSize: 12, color: Color(0xFF1A1A2E)),
            weekendTextStyle: TextStyle(
                fontSize: 12, color: Colors.grey[600]),
          ),
          calendarBuilders: CalendarBuilders(
            markerBuilder: (ctx, day, events) {
              final normalizedDay = _normalize(day);
              final hasDeadline   = _deadlineDates.contains(normalizedDay);
              final hasSessions   = events.isNotEmpty;
              if (!hasSessions && !hasDeadline) return const SizedBox();
              final colors = <Color>[];
              for (final e in events) {
                colors.add(_hexColor(e.color));
                if (colors.length >= 3) break;
              }
              return Positioned(
                bottom: 4,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ...colors.map((c) => Container(
                      width: 4, height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                          color: c, shape: BoxShape.circle),
                    )),
                    if (hasDeadline)
                      Container(
                        width: 5, height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: const BoxDecoration(
                            color: Color(0xFFE24B4A),
                            shape: BoxShape.circle),
                      ),
                  ],
                ),
              );
            },
            defaultBuilder: (ctx, day, focusedDay) {
              if (!_deadlineDates.contains(_normalize(day))) return null;
              return Container(
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE24B4A).withOpacity(0.08),
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: const Color(0xFFE24B4A).withOpacity(0.5),
                      width: 1.2),
                ),
                child: Center(
                  child: Text('${day.day}',
                      style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFE24B4A),
                          fontWeight: FontWeight.w600)),
                ),
              );
            },
            todayBuilder: (ctx, day, focusedDay) {
              final hasDeadline = _deadlineDates.contains(_normalize(day));
              return Container(
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: hasDeadline
                      ? const Color(0xFFE24B4A)
                      : const Color(0xFF1A1A2E),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text('${day.day}',
                      style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.bold)),
                ),
              );
            },
          ),
          onDaySelected: (selected, focused) => setState(() {
            _selectedDay = selected;
            _focusedDay  = focused;
          }),
          onPageChanged: (focused) => setState(() => _focusedDay = focused),
        ),
      ),

      // Légende + banner
      Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
        child: Column(children: [
          _buildLegende(),
          const SizedBox(height: 8),
          _buildWeekBanner(),
        ]),
      ),

      // Sessions + deadlines du jour
      Expanded(
        child: (_sessionsSelected.isEmpty && _deadlinesSelected.isEmpty)
            ? _buildJourVide()
            : _buildSessionsList(),
      ),
    ]);
  }

  Widget _buildLegende() {
    if (_deadlineDates.isEmpty) return const SizedBox();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8,
            decoration: const BoxDecoration(
                color: Color(0xFFE24B4A), shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text('Examen / DS',
            style: TextStyle(fontSize: 10,
                fontWeight: FontWeight.w500, color: Colors.grey[600])),
      ],
    );
  }

  Widget _buildWeekBanner() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: kPrimary.withOpacity(0.06),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(children: [
      const Icon(Icons.calendar_view_week_rounded, color: kPrimary, size: 15),
      const SizedBox(width: 8),
      Expanded(
        child: Text('$_totalSemaine sessions  ·  $_faitesSemaine faites',
            style: const TextStyle(fontSize: 11,
                fontWeight: FontWeight.w500, color: kPrimary)),
      ),
      GestureDetector(
        onTap: () => showDialog(
            context: context,
            builder: (_) => ReevaluationDialog(onReEvaluated: _loadSessions)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
              color: kPrimary, borderRadius: BorderRadius.circular(8)),
          child: const Text('Réévaluer',
              style: TextStyle(fontSize: 9,
                  fontWeight: FontWeight.w600, color: Colors.white)),
        ),
      ),
    ]),
  );

  Widget _buildSessionsList() {
    final deadlines = _deadlinesSelected;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        Text(_formatJour(_selectedDay),
            style: const TextStyle(fontSize: 12,
                fontWeight: FontWeight.w600, color: Color(0xFF1A1A2E))),
        const SizedBox(height: 10),
        ...deadlines.map((d) => _DeadlineCard(deadline: d)),
        if (deadlines.isNotEmpty) const SizedBox(height: 4),
        ..._sessionsSelected.map((s) => _SessionCard(
          session: s,
          couleur: _hexColor(s.color),
          onTap:   () => _ouvrirDetail(s),
          onCheck: () => _toggleFaite(s),
        )),
      ],
    );
  }

  Widget _buildJourVide() {
    final deadlines = _deadlinesSelected;
    if (deadlines.isNotEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          Text(_formatJour(_selectedDay),
              style: const TextStyle(fontSize: 12,
                  fontWeight: FontWeight.w600, color: Color(0xFF1A1A2E))),
          const SizedBox(height: 10),
          ...deadlines.map((d) => _DeadlineCard(deadline: d)),
        ],
      );
    }
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
              color: kPrimary.withOpacity(0.07), shape: BoxShape.circle),
          child: const Icon(Icons.event_available_rounded,
              color: kPrimary, size: 36),
        ),
        const SizedBox(height: 14),
        const Text('Aucune session ce jour',
            style: TextStyle(fontSize: 15,
                fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
        const SizedBox(height: 6),
        Text('Appuie sur + pour en ajouter une',
            style: TextStyle(fontSize: 12, color: Colors.grey[500])),
      ]),
    );
  }

  Widget _buildEtatVide() => SizedBox(
    width: double.infinity,
    child: SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
                color: kPrimary.withOpacity(0.07), shape: BoxShape.circle),
            child: const Icon(Icons.auto_awesome_rounded,
                color: kPrimary, size: 48),
          ),
          const SizedBox(height: 20),
          const Text('Pas encore de planning',
              style: TextStyle(fontSize: 18,
                  fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
          const SizedBox(height: 8),
          Text('Génère ton premier planning IA\nen quelques étapes',
              style: TextStyle(fontSize: 13, color: Colors.grey[500]),
              textAlign: TextAlign.center),
          const SizedBox(height: 28),
          ElevatedButton.icon(
            onPressed: () async {
              final result = await Navigator.push<bool>(context,
                  MaterialPageRoute(builder: (_) => const PlannerFormScreen()));
              if (result == true) _loadSessions();
            },
            icon: const Icon(Icons.auto_awesome_rounded,
                color: Colors.white, size: 18),
            label: const Text('Créer mon planning',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600)),
            style: ElevatedButton.styleFrom(
              backgroundColor: kPrimary,
              padding: const EdgeInsets.symmetric(
                  horizontal: 24, vertical: 13),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
          ),
        ]),
      ),
    ),
  );

  Widget _buildFAB() => FloatingActionButton(
    onPressed: _ouvrirFAB,
    backgroundColor: kPrimary,
    elevation: 2,
    child: const Icon(Icons.add_rounded, color: Colors.white),
  );
}

// ══════════════════════════════════════════════════════════════════════════════
//  SESSION CARD
// ══════════════════════════════════════════════════════════════════════════════

class _SessionCard extends StatelessWidget {
  final StudySession session;
  final Color        couleur;
  final VoidCallback onTap;
  final VoidCallback onCheck;

  const _SessionCard({
    required this.session,
    required this.couleur,
    required this.onTap,
    required this.onCheck,
  });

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
      case 'critical': return 'Critique';
      case 'high':     return 'Priorité haute';
      case 'medium':   return 'Priorité moyenne';
      default:         return 'Révision légère';
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: session.completed ? Colors.grey[50] : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: session.completed ? Colors.grey[200]! : Colors.grey[100]!),
        ),
        child: Row(children: [
          Container(
            width: 3, height: 50,
            decoration: BoxDecoration(
              color: session.completed ? Colors.grey[300] : couleur,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(session.subjectName,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: session.completed
                          ? Colors.grey[400]
                          : const Color(0xFF1A1A2E),
                      decoration: session.completed
                          ? TextDecoration.lineThrough
                          : null,
                    )),
                const SizedBox(height: 3),
                Text(
                  '${session.startTime} – ${session.endTime}  ·  ${session.durationLabel}',
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: session.completed
                        ? Colors.grey[100]
                        : _priorityColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    session.completed ? 'Terminée' : _priorityLabel,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: session.completed
                          ? Colors.grey[400]
                          : _priorityColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onCheck,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 24, height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: session.completed ? kPrimary : Colors.transparent,
                border: Border.all(
                    color: session.completed ? kPrimary : Colors.grey[300]!,
                    width: 1.5),
              ),
              child: session.completed
                  ? const Icon(Icons.check_rounded,
                  color: Colors.white, size: 14)
                  : null,
            ),
          ),
        ]),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  DEADLINE CARD
// ══════════════════════════════════════════════════════════════════════════════

class _DeadlineCard extends StatelessWidget {
  final Deadline deadline;
  const _DeadlineCard({required this.deadline});

  String _formatDate(DateTime d) {
    const mois = ['jan','fév','mar','avr','mai','juin',
      'juil','août','sep','oct','nov','déc'];
    return '${d.day} ${mois[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final jours  = deadline.date.difference(DateTime.now()).inDays;
    final urgent = jours <= 7;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFCEBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: const Color(0xFFE24B4A).withOpacity(0.3)),
      ),
      child: Row(children: [
        Container(
          width: 38, height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFFE24B4A).withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.event_rounded,
              color: Color(0xFFE24B4A), size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(deadline.title,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A2E))),
              const SizedBox(height: 2),
              Text(
                '${deadline.subjectName ?? ''}  ·  ${_formatDate(deadline.date)}',
                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: urgent
                ? const Color(0xFFE24B4A)
                : const Color(0xFFE24B4A).withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            jours == 0 ? "Aujourd'hui !" : 'J-$jours',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: urgent ? Colors.white : const Color(0xFFE24B4A),
            ),
          ),
        ),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  FAB SHEET
// ══════════════════════════════════════════════════════════════════════════════

class _FABSheet extends StatelessWidget {
  final DateTime selectedDay;
  const _FABSheet({required this.selectedDay});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Container(width: 36, height: 4,
              decoration: BoxDecoration(color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 14),
          const Text('Ajouter', style: TextStyle(fontSize: 15,
              fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
          const SizedBox(height: 12),
          _FABAction(
            icon: Icons.add_circle_outline_rounded,
            iconColor: kPrimary,
            iconBg: const Color(0xFFE1F5EE),
            label: 'Ajouter une session',
            sub: 'Créer manuellement sur ce jour',
            onTap: () => Navigator.pop(context, 'session'),
          ),
          const SizedBox(height: 8),
          _FABAction(
            icon: Icons.event_rounded,
            iconColor: const Color(0xFFE24B4A),
            iconBg: const Color(0xFFFCEBEB),
            label: 'Ajouter un examen',
            sub: 'Nouvelle échéance urgente',
            onTap: () => Navigator.pop(context, 'examen'),
          ),
          const SizedBox(height: 8),
          _FABAction(
            icon: Icons.refresh_rounded,
            iconColor: const Color(0xFFBA7517),
            iconBg: const Color(0xFFFAEEDA),
            label: 'Réévaluer maintenant',
            sub: 'Régénérer le planning IA',
            onTap: () => Navigator.pop(context, 'reevaluer'),
          ),
        ],
      ),
    );
  }
}

class _FABAction extends StatelessWidget {
  final IconData icon;
  final Color    iconColor, iconBg;
  final String   label, sub;
  final VoidCallback onTap;

  const _FABAction({
    required this.icon, required this.iconColor, required this.iconBg,
    required this.label, required this.sub, required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[100]!),
      ),
      child: Row(children: [
        Container(width: 36, height: 36,
            decoration: BoxDecoration(
                color: iconBg, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: iconColor, size: 18)),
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