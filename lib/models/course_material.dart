// lib/models/course_material.dart

/// Modèle principal retourné par GET /api/materials/etudiant/{id}
/// Correspond au CourseMaterialDTO du backend.
class CoursMaterial {
  final int     idSupport;
  final String  title;
  final String  type;
  final String  filePath;
  final String  summary;
  final String  content;
  final int?    matiereId;
  final String? matiereNom;
  final String? semestre;

  const CoursMaterial({
    required this.idSupport,
    required this.title,
    required this.type,
    required this.filePath,
    required this.summary,
    required this.content,
    this.matiereId,
    this.matiereNom,
    this.semestre,
  });

  factory CoursMaterial.fromJson(Map<String, dynamic> json) => CoursMaterial(
    idSupport:  (json['idSupport']  as num?)?.toInt() ?? 0,
    title:      json['title']       as String? ?? '',
    type:       json['type']        as String? ?? '',
    filePath:   json['filePath']    as String? ?? '',
    summary:    json['summary']     as String? ?? '',
    content:    json['content']     as String? ?? '',
    matiereId:  (json['matiereId']  as num?)?.toInt(),
    matiereNom: json['matiereNom']  as String?,
    semestre:   json['semestre']    as String?,
  );

  Map<String, dynamic> toJson() => {
    'idSupport':  idSupport,
    'title':      title,
    'type':       type,
    'filePath':   filePath,
    'summary':    summary,
    'content':    content,
    'matiereId':  matiereId,
    'matiereNom': matiereNom,
    'semestre':   semestre,
  };
}