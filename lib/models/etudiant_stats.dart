class MatiereStats {
  final int?    matiereId;
  final String  matiere;    // nom de la matière (conservé pour compat)
  final String? semestre;
  final int     nbDocs;

  const MatiereStats({
    this.matiereId,
    required this.matiere,
    this.semestre,
    required this.nbDocs,
  });

  factory MatiereStats.fromJson(Map<String, dynamic> json) => MatiereStats(
        matiereId: json['matiereId'] as int?,
        matiere:   (json['matiereNom'] as String?)
                ?? (json['matiere']    as String?)
                ?? '',
        semestre:  (json['semestre'] as String?) ?? (json['semester'] as String?),
        nbDocs:    (json['nbDocs'] as num?)?.toInt() ?? 0,
      );
}

class EtudiantStats {
  final int     etudiantId;
  final String  nom;
  final String? prenom;
  final String? email;
  final String  filiere;
  final List<MatiereStats> matieres;

  const EtudiantStats({
    required this.etudiantId,
    required this.nom,
    this.prenom,
    this.email,
    required this.filiere,
    required this.matieres,
  });

  int get totalDocs =>
      matieres.fold(0, (sum, m) => sum + m.nbDocs);

  String get initiales {
    final p = prenom?.isNotEmpty == true ? prenom![0].toUpperCase() : '';
    final n = nom.isNotEmpty ? nom[0].toUpperCase() : '?';
    return p.isNotEmpty ? '$p$n' : n;
  }

  String get nomComplet =>
      [prenom, nom].where((s) => s != null && s.isNotEmpty).join(' ');

  factory EtudiantStats.fromJson(Map<String, dynamic> json) => EtudiantStats(
        etudiantId: json['etudiantId'] as int? ?? 0,
        nom:        json['nom']        as String? ?? '',
        prenom:     json['prenom']     as String?,
        email:      json['email']      as String?,
        filiere:    json['filiere']    as String? ?? '',
        matieres:   (json['matieres'] as List<dynamic>? ?? [])
            .map((m) => MatiereStats.fromJson(m as Map<String, dynamic>))
            .toList(),
      );
}
