class FlashcardItem {
  final int    id;
  final String question;
  final String reponse;
  final int    position;

  const FlashcardItem({
    required this.id,
    required this.question,
    required this.reponse,
    required this.position,
  });

  factory FlashcardItem.fromJson(Map<String, dynamic> json) {
    return FlashcardItem(
      id:       (json['id']       as num?)?.toInt() ?? 0,
      question: json['question']  as String? ?? '',
      reponse:  json['reponse']   as String? ?? '',
      position: (json['position'] as num?)?.toInt() ?? 0,
    );
  }
}

class FlashcardResponse {
  final int                 templateId;
  final String              titre;
  final String              matiereNom;
  final int                 matiereId;
  final bool                isNew;
  final int                 total;
  final List<FlashcardItem> flashcards;

  const FlashcardResponse({
    required this.templateId,
    required this.titre,
    required this.matiereNom,
    required this.matiereId,
    required this.isNew,
    required this.total,
    required this.flashcards,
  });

  factory FlashcardResponse.fromJson(Map<String, dynamic> json) {
    return FlashcardResponse(
      templateId: (json['templateId'] as num?)?.toInt() ?? 0,
      titre:      json['titre']      as String? ?? '',
      matiereNom: json['matiereNom'] as String? ?? '',
      matiereId:  (json['matiereId'] as num?)?.toInt() ?? 0,
      isNew:      json['isNew']      as bool?   ?? true,
      total:      (json['total']     as num?)?.toInt() ?? 0,
      flashcards: (json['flashcards'] as List? ?? [])
          .map((e) => FlashcardItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
