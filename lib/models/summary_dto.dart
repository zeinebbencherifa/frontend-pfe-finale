class SummaryDto {
  final int    coursId;
  final String title;
  final String matiereNom;
  final int?   matiereId;
  final String resume;

  const SummaryDto({
    required this.coursId,
    required this.title,
    required this.matiereNom,
    this.matiereId,
    required this.resume,
  });

  factory SummaryDto.fromJson(Map<String, dynamic> json) {
    return SummaryDto(
      coursId:    (json['coursId'] as num).toInt(),
      title:      json['title']      as String? ?? '',
      matiereNom: json['matiereNom'] as String? ?? '',
      matiereId:  json['matiereId'] != null
                      ? (json['matiereId'] as num).toInt()
                      : null,
      resume:     json['resume']     as String? ?? '',
    );
  }
}
