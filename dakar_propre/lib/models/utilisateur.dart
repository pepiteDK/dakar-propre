/// Correspond à UtilisateurDto côté Spring Boot.
class Utilisateur {
  final int id;
  final String prenom;
  final String nom;
  final String telephone;
  final String? email;
  final String role; // "CITOYEN" ou "ADMIN"
  final int? communeId;
  final String? communeNom;
  final int points;

  Utilisateur({
    required this.id,
    required this.prenom,
    required this.nom,
    required this.telephone,
    this.email,
    required this.role,
    this.communeId,
    this.communeNom,
    required this.points,
  });

  bool get estAdmin => role == 'ADMIN';

  String get initiales =>
      '${prenom.isNotEmpty ? prenom[0] : ''}${nom.isNotEmpty ? nom[0] : ''}'.toUpperCase();

  factory Utilisateur.fromJson(Map<String, dynamic> json) => Utilisateur(
        id: (json['id'] as num).toInt(),
        prenom: json['prenom'] as String,
        nom: json['nom'] as String,
        telephone: json['telephone'] as String,
        email: json['email'] as String?,
        role: json['role'] as String,
        communeId: (json['communeId'] as num?)?.toInt(),
        communeNom: json['communeNom'] as String?,
        points: (json['points'] as num?)?.toInt() ?? 0,
      );
}
