// lib/models/study_session.dart

// ══════════════════════════════════════════════════════════════════════════════
//  StudySession — une session d'étude
// ══════════════════════════════════════════════════════════════════════════════

class StudySession {
  final int?     id;
  final String   subjectName;
  final int?     subjectId;
  final String   color;
  final DateTime date;
  final String   startTime;   // "09:00"
  final int      durationMin;
  final String   priority;    // 'critical' | 'high' | 'medium' | 'low'
  final bool     completed;
  final bool     manual;

  StudySession({
    this.id,
    required this.subjectName,
    this.subjectId,
    required this.color,
    required this.date,
    required this.startTime,
    required this.durationMin,
    required this.priority,
    this.completed = false,
    this.manual    = false,
  });

  // Calcule l'heure de fin
  String get endTime {
    final parts    = startTime.split(':');
    final h        = int.parse(parts[0]);
    final m        = int.parse(parts[1]);
    final total    = h * 60 + m + durationMin;
    return '${(total ~/ 60).toString().padLeft(2, '0')}:'
        '${(total % 60).toString().padLeft(2, '0')}';
  }

  // Durée lisible
  String get durationLabel {
    if (durationMin < 60) return '${durationMin}min';
    final h = durationMin ~/ 60;
    final m = durationMin % 60;
    return m == 0 ? '${h}h' : '${h}h${m.toString().padLeft(2, '0')}';
  }

  StudySession copyWith({bool? completed}) => StudySession(
    id:          id,
    subjectName: subjectName,
    subjectId:   subjectId,
    color:       color,
    date:        date,
    startTime:   startTime,
    durationMin: durationMin,
    priority:    priority,
    completed:   completed ?? this.completed,
    manual:      manual,
  );

  factory StudySession.fromJson(Map<String, dynamic> j) => StudySession(
    id:          j['id'] as int?,
    subjectName: j['subjectName'] as String? ?? '',
    subjectId:   (j['subjectId']  as num?)?.toInt(),
    color:       j['color']       as String? ?? '#1D9E75',
    date:        DateTime.parse(j['date'] as String),
    startTime:   j['startTime']   as String? ?? '09:00',
    durationMin: (j['durationMin'] as num?)?.toInt() ?? 60,
    priority:    j['priority']    as String? ?? 'medium',
    completed:   j['completed']   as bool?   ?? false,
    manual:      j['manual']      as bool?   ?? false,
  );

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'subjectName': subjectName,
    'subjectId':   subjectId,
    'color':       color,
    'date':        '${date.year}-${date.month.toString().padLeft(2,'0')}-${date.day.toString().padLeft(2,'0')}',
    'startTime':   startTime,
    'durationMin': durationMin,
    'priority':    priority,
    'completed':   completed,
    'manual':      manual,
  };
}

// ══════════════════════════════════════════════════════════════════════════════
//  Deadline — un examen ou devoir
// ══════════════════════════════════════════════════════════════════════════════

class Deadline {
  final int?     id;
  final int?     studentId;
  final String   title;
  final DateTime date;
  final int?     subjectId;
  final String?  subjectName;

  Deadline({
    this.id,
    this.studentId,
    required this.title,
    required this.date,
    this.subjectId,
    this.subjectName,
  });

  int  get daysLeft  => date.difference(DateTime.now()).inDays;
  bool get isUrgent  => daysLeft <= 7;

  factory Deadline.fromJson(Map<String, dynamic> j) {
    // Le backend retourne subject comme objet imbriqué
    final subjectObj = j['subject'] as Map<String, dynamic>?;
    return Deadline(
      id:          j['id']         as int?,
      studentId:   j['studentId']  as int?,
      title:       j['title']      as String? ?? '',
      date:        DateTime.parse(j['date'] as String),
      subjectId:   subjectObj != null
          ? (subjectObj['id'] as num?)?.toInt()
          : (j['subjectId'] as num?)?.toInt(),
      subjectName: subjectObj != null
          ? subjectObj['name'] as String?
          : j['subjectName'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'title':      title,
    'subjectId':  subjectId,
    'date':       '${date.year}-${date.month.toString().padLeft(2,'0')}-${date.day.toString().padLeft(2,'0')}',
  };
}

// ══════════════════════════════════════════════════════════════════════════════
//  DeadlineInput — envoyé au backend pour créer une échéance
// ══════════════════════════════════════════════════════════════════════════════

class DeadlineInput {
  final int    subjectId;
  final String subjectName;
  final String title;
  final DateTime date;

  DeadlineInput({
    required this.subjectId,
    required this.subjectName,
    required this.title,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
    'subjectId':   subjectId,
    'subjectName': subjectName,
    'title':       title,
    'date':        '${date.year}-${date.month.toString().padLeft(2,'0')}-${date.day.toString().padLeft(2,'0')}',
  };
}

// ══════════════════════════════════════════════════════════════════════════════
//  SubjectConfig — config d'une matière pour le planning
// ══════════════════════════════════════════════════════════════════════════════

class SubjectConfig {
  final int    subjectId;
  final String subjectName;
  final String level;      // 'easy' | 'medium' | 'hard'
  int?         quizScore;  // % récupéré auto depuis le backend

  SubjectConfig({
    required this.subjectId,
    required this.subjectName,
    required this.level,
    this.quizScore,
  });

  Map<String, dynamic> toJson() => {
    'subjectId':   subjectId,
    'subjectName': subjectName,
    'level':       level,
    if (quizScore != null) 'quizScore': quizScore,
  };
}

// ══════════════════════════════════════════════════════════════════════════════
//  PlannerInput — tout ce qu'on envoie pour générer le planning
// ══════════════════════════════════════════════════════════════════════════════

class PlannerInput {
  final List<SubjectConfig>  subjects;
  final List<DeadlineInput>  deadlines;
  final String               goal;          // 'exam' | 'revise' | 'catch'
  final Map<String, double>  availability;  // 'Monday' → 3.0

  PlannerInput({
    required this.subjects,
    required this.deadlines,
    required this.goal,
    required this.availability,
  });

  Map<String, dynamic> toJson() => {
    'subjects':     subjects.map((s) => s.toJson()).toList(),
    'deadlines':    deadlines.map((d) => d.toJson()).toList(),
    'goal':         goal,
    'availability': availability,
  };
}
