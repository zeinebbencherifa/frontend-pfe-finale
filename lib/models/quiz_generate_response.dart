// lib/models/quiz_generate_response.dart
//
// Correspond à QuizGenerateDTO (backend) :
//   templateId, titre, matiereNom, matiereId, isNew, questions[]
//
// Et QuizGenerateDTO.QuestionDTO :
//   questionId, statement, choix, correctAnswer, explanation

class QuizGenerateResponse {
  final int                   templateId;
  final String                titre;
  final String                matiereNom;
  final int                   matiereId;
  final bool                  isNew;
  final List<QuizQuestionDTO> questions;

  const QuizGenerateResponse({
    required this.templateId,
    required this.titre,
    required this.matiereNom,
    required this.matiereId,
    required this.isNew,
    required this.questions,
  });

  factory QuizGenerateResponse.fromJson(Map<String, dynamic> json) {
    return QuizGenerateResponse(
      templateId: (json['templateId'] as num).toInt(),
      titre:      json['titre']      as String? ?? '',
      matiereNom: json['matiereNom'] as String? ?? '',
      matiereId:  (json['matiereId'] as num?)?.toInt() ?? 0,
      isNew:      json['isNew']      as bool?   ?? true,
      questions:  (json['questions'] as List? ?? [])
          .map((e) => QuizQuestionDTO.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class QuizQuestionDTO {
  final int          questionId;
  final String       statement;
  final List<String> choix;

  /// Lettre de la bonne réponse : "A", "B", "C" ou "D"
  /// Champ backend : correctAnswer  (anciennement reponseCorrecte)
  final String reponseCorrecte;

  /// Champ backend : explanation  (anciennement explication)
  final String explication;

  const QuizQuestionDTO({
    required this.questionId,
    required this.statement,
    required this.choix,
    required this.reponseCorrecte,
    required this.explication,
  });

  factory QuizQuestionDTO.fromJson(Map<String, dynamic> json) {
    return QuizQuestionDTO(
      questionId: (json['questionId'] as num).toInt(),
      statement:  json['statement'] as String? ?? '',
      choix:      (json['choix'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
      // Priorité au nouveau nom de champ backend, fallback sur l'ancien
      reponseCorrecte: (json['correctAnswer']  as String?)
          ?? (json['reponseCorrecte'] as String?)
          ?? 'A',
      explication:     (json['explanation']    as String?)
          ?? (json['explication']    as String?)
          ?? '',
    );
  }
}