// lib/models/quiz_historique.dart
//
// Correspond à QuizHistoriqueDTO (backend).
// passedAt est un LocalDateTime Spring → sérialisé en tableau JSON
// [year, month, day, hour, minute, second, nano] ou en String ISO.

class QuizHistorique {
  final int     attemptId;
  final int?    templateId;
  final int?    matiereId;
  final String  titre;
  final String  matiereNom;
  final int     score;
  final int     total;
  final int     pourcentage;
  final String  passedAt;
  final int     nbTentatives;

  /// true = le template (actif ou archivé) existe encore,
  /// le quiz peut être repassé.
  final bool canRetake;

  const QuizHistorique({
    required this.attemptId,
    this.templateId,
    this.matiereId,
    required this.titre,
    required this.matiereNom,
    required this.score,
    required this.total,
    required this.pourcentage,
    required this.passedAt,
    required this.nbTentatives,
    required this.canRetake,
  });

  // ── Normalise le passedAt Spring LocalDateTime ──────────────────────────
  // Spring peut envoyer soit :
  //   • un tableau  [2024, 4, 13, 10, 30, 0, 0]
  //   • une String  "2024-04-13T10:30:00"
  static String _parsePassedAt(dynamic raw) {
    if (raw == null) return '';
    if (raw is String) return raw;
    if (raw is List && raw.length >= 6) {
      final y  = raw[0].toString().padLeft(4, '0');
      final mo = raw[1].toString().padLeft(2, '0');
      final d  = raw[2].toString().padLeft(2, '0');
      final h  = raw[3].toString().padLeft(2, '0');
      final mi = raw[4].toString().padLeft(2, '0');
      final s  = raw[5].toString().padLeft(2, '0');
      return '$y-$mo-${d}T$h:$mi:$s';
    }
    return raw.toString();
  }

  factory QuizHistorique.fromJson(Map<String, dynamic> json) {
    return QuizHistorique(
      attemptId:    (json['attemptId']   as num).toInt(),
      templateId:   (json['templateId']  as num?)?.toInt(),
      matiereId:    (json['matiereId']   as num?)?.toInt(),
      titre:        json['titre']        as String? ?? 'Quiz',
      matiereNom:   json['matiereNom']   as String? ?? '',
      score:        (json['score']       as num).toInt(),
      total:        (json['total']       as num).toInt(),
      pourcentage:  (json['pourcentage'] as num).toInt(),
      passedAt:     _parsePassedAt(json['passedAt']),
      nbTentatives: (json['nbTentatives'] as num?)?.toInt() ?? 1,
      canRetake:    json['canRetake']    as bool? ?? false,
    );
  }
}