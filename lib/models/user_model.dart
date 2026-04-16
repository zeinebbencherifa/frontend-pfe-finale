class UserModel {
  final String nom;
  final String prenom;
  final String email;
  final String token;

  UserModel({required this.nom, required this.prenom, 
             required this.email, required this.token});

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    nom:    json['nom']   ?? '',
    prenom: json['prenom'] ?? '',
    email:  json['email'] ?? '',
    token:  json['token'] ?? '',
  );
}