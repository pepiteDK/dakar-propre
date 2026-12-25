import '../core/format.dart';
import 'signalement.dart';
import 'utilisateur.dart';

/// GET /api/profil
class Profil {
  final Utilisateur utilisateur;
  final String niveau;
  final String? prochainNiveau;
  final int? pointsPourProchainNiveau;
  final int? rangCommune;
  final Statistiques statistiques;

  Profil({
    required this.utilisateur,
    required this.niveau,
    this.prochainNiveau,
    this.pointsPourProchainNiveau,
    this.rangCommune,
    required this.statistiques,
  });

  /// Progression vers le niveau suivant, entre 0 et 1 (seuils 50 et 200 côté serveur).
  double get progression {
    final p = utilisateur.points;
    if (prochainNiveau == null) return 1;
    final debut = p >= 50 ? 50 : 0;
    final fin = p >= 50 ? 200 : 50;
    return ((p - debut) / (fin - debut)).clamp(0, 1).toDouble();
  }

  factory Profil.fromJson(Map<String, dynamic> j) => Profil(
        utilisateur: Utilisateur.fromJson(j['utilisateur'] as Map<String, dynamic>),
        niveau: j['niveau'] as String,
        prochainNiveau: j['prochainNiveau'] as String?,
        pointsPourProchainNiveau: (j['pointsPourProchainNiveau'] as num?)?.toInt(),
        rangCommune: (j['rangCommune'] as num?)?.toInt(),
        statistiques: Statistiques.fromJson(j['statistiques'] as Map<String, dynamic>),
      );
}

class EntreeClassement {
  final int rang;
  final String nom;
  final int points;
  final bool moi;
  EntreeClassement({required this.rang, required this.nom, required this.points, required this.moi});

  factory EntreeClassement.fromJson(Map<String, dynamic> j) => EntreeClassement(
        rang: (j['rang'] as num).toInt(),
        nom: j['nom'] as String,
        points: (j['points'] as num).toInt(),
        moi: j['moi'] as bool,
      );
}

/// GET /api/profil/classement
class Classement {
  final String communeNom;
  final List<EntreeClassement> top;
  final EntreeClassement moi;
  Classement({required this.communeNom, required this.top, required this.moi});

  factory Classement.fromJson(Map<String, dynamic> j) => Classement(
        communeNom: j['communeNom'] as String,
        top: (j['top'] as List).map((e) => EntreeClassement.fromJson(e as Map<String, dynamic>)).toList(),
        moi: EntreeClassement.fromJson(j['moi'] as Map<String, dynamic>),
      );
}

/// Une notification de l'écran « Alertes ».
class AppNotification {
  final int id;
  final String titre;
  final String message;
  final bool lu;
  final int? signalementId;
  final DateTime createdAt;

  AppNotification({
    required this.id,
    required this.titre,
    required this.message,
    required this.lu,
    this.signalementId,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: (j['id'] as num).toInt(),
        titre: j['titre'] as String,
        message: j['message'] as String,
        lu: j['lu'] as bool,
        signalementId: (j['signalementId'] as num?)?.toInt(),
        createdAt: Format.lireDate(j['createdAt']),
      );
}
