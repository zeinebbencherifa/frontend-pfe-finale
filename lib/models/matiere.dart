class Matiere {
  final int id;
  final String nom;
  final String? semestre;
  final int filiereId;

  const Matiere({
    required this.id,
    required this.nom,
    this.semestre,
    required this.filiereId,
  });

  factory Matiere.fromJson(Map<String, dynamic> json) => Matiere(
        id:        json['id'] as int,
        nom:       (json['name'] as String?) ?? (json['nom'] as String?) ?? '',
        semestre:  (json['semester'] as String?) ?? (json['semestre'] as String?),
        filiereId: (json['track']?['id'] as int?)
                ?? (json['filiereId'] as int?)
                ?? (json['filiere']?['id'] as int?)
                ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'name':     nom,
        'semester': semestre,
      };
}
