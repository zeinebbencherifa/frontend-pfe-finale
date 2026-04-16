class QuizQuestion {
  final String       question;
  final List<String> choix;
  final String       reponseCorrecte; // "A", "B", "C" ou "D"
  final String       explication;

  const QuizQuestion({
    required this.question,
    required this.choix,
    required this.reponseCorrecte,
    required this.explication,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    return QuizQuestion(
      question:        json['question']        as String? ?? '',
      choix:           (json['choix'] as List?)
                         ?.map((e) => e.toString()).toList() ?? [],
      reponseCorrecte: json['reponseCorrecte'] as String? ?? 'A',
      explication:     json['explication']     as String? ?? '',
    );
  }
}
