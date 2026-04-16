class Filiere {
  final int id;
  final String nom;
  final String? description;

  const Filiere({
    required this.id,
    required this.nom,
    this.description,
  });

  factory Filiere.fromJson(Map<String, dynamic> json) => Filiere(
    id:          json['id'] as int,
    nom:         (json['name'] as String?) ?? (json['nom'] as String?) ?? '',
    description: json['description'] as String?,
  );
  Map<String, dynamic> toJson() => {
        'name': nom,
      };
}
