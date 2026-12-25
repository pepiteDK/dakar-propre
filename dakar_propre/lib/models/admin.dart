import '../core/format.dart';
import 'signalement.dart';

/// Une page de résultats (PageDto côté Spring).
class PageResultats<T> {
  final List<T> contenu;
  final int page;
  final int totalElements;
  final int totalPages;
  PageResultats({required this.contenu, required this.page, required this.totalElements, required this.totalPages});

  bool get aUneSuite => page + 1 < totalPages;

  factory PageResultats.fromJson(Map<String, dynamic> j, T Function(Map<String, dynamic>) lire) => PageResultats(
        contenu: (j['contenu'] as List).map((e) => lire(e as Map<String, dynamic>)).toList(),
        page: (j['page'] as num).toInt(),
        totalElements: (j['totalElements'] as num).toInt(),
        totalPages: (j['totalPages'] as num).toInt(),
      );
}

/// Une ligne de la liste admin (AdminSignalementResumeDto).
class AdminSignalement {
  final int id;
  final String reference;
  final String? description;
  final TypeDechet typeDechet;
  final Statut statut;
  final String? adresse;
  final String? communeNom;
  final String citoyenNom;
  final String? photoUrl;
  final int joursDepuisSignalement;
  final DateTime createdAt;

  AdminSignalement({
    required this.id,
    required this.reference,
    this.description,
    required this.typeDechet,
    required this.statut,
    this.adresse,
    this.communeNom,
    required this.citoyenNom,
    this.photoUrl,
    required this.joursDepuisSignalement,
    required this.createdAt,
  });

  String get titre => (adresse != null && adresse!.isNotEmpty) ? adresse! : 'Déchets ${typeDechet.libelle.toLowerCase()}';

  factory AdminSignalement.fromJson(Map<String, dynamic> j) => AdminSignalement(
        id: (j['id'] as num).toInt(),
        reference: j['reference'] as String,
        description: j['description'] as String?,
        typeDechet: TypeDechet.depuis(j['typeDechet'] as String?),
        statut: Statut.depuis(j['statut'] as String?),
        adresse: j['adresse'] as String?,
        communeNom: j['communeNom'] as String?,
        citoyenNom: j['citoyenNom'] as String,
        photoUrl: j['photoUrl'] as String?,
        joursDepuisSignalement: (j['joursDepuisSignalement'] as num).toInt(),
        createdAt: Format.lireDate(j['createdAt']),
      );
}

class CitoyenInfo {
  final int id;
  final String prenom;
  final String nom;
  final String telephone;
  CitoyenInfo({required this.id, required this.prenom, required this.nom, required this.telephone});

  factory CitoyenInfo.fromJson(Map<String, dynamic> j) => CitoyenInfo(
        id: (j['id'] as num).toInt(),
        prenom: j['prenom'] as String,
        nom: j['nom'] as String,
        telephone: j['telephone'] as String,
      );
}

/// Écran « Traiter un signalement » : le détail + qui l'a envoyé.
class AdminDetail {
  final SignalementDetail signalement;
  final CitoyenInfo citoyen;
  AdminDetail(this.signalement, this.citoyen);

  factory AdminDetail.fromJson(Map<String, dynamic> j) => AdminDetail(
        SignalementDetail.fromJson(j['signalement'] as Map<String, dynamic>),
        CitoyenInfo.fromJson(j['citoyen'] as Map<String, dynamic>),
      );
}

class PointCarte {
  final int id;
  final String reference;
  final double latitude;
  final double longitude;
  final Statut statut;
  final TypeDechet typeDechet;
  final DateTime createdAt;

  PointCarte({
    required this.id,
    required this.reference,
    required this.latitude,
    required this.longitude,
    required this.statut,
    required this.typeDechet,
    required this.createdAt,
  });

  factory PointCarte.fromJson(Map<String, dynamic> j) => PointCarte(
        id: (j['id'] as num).toInt(),
        reference: j['reference'] as String,
        latitude: (j['latitude'] as num).toDouble(),
        longitude: (j['longitude'] as num).toDouble(),
        statut: Statut.depuis(j['statut'] as String?),
        typeDechet: TypeDechet.depuis(j['typeDechet'] as String?),
        createdAt: Format.lireDate(j['createdAt']),
      );
}

class CommuneCompte {
  final String commune;
  final int nombre;
  CommuneCompte(this.commune, this.nombre);
}

/// GET /api/admin/tableau-de-bord
class TableauDeBord {
  final int signales, enCours, nettoyes, rejetes, nettoyesCeMois, citoyensActifs;
  final double? delaiMoyenJours;
  final List<CommuneCompte> ouvertsParCommune;
  final List<AdminSignalement> prioritaires;

  TableauDeBord({
    required this.signales,
    required this.enCours,
    required this.nettoyes,
    required this.rejetes,
    required this.nettoyesCeMois,
    required this.citoyensActifs,
    this.delaiMoyenJours,
    required this.ouvertsParCommune,
    required this.prioritaires,
  });

  factory TableauDeBord.fromJson(Map<String, dynamic> j) => TableauDeBord(
        signales: (j['signales'] as num).toInt(),
        enCours: (j['enCours'] as num).toInt(),
        nettoyes: (j['nettoyes'] as num).toInt(),
        rejetes: (j['rejetes'] as num?)?.toInt() ?? 0,
        nettoyesCeMois: (j['nettoyesCeMois'] as num).toInt(),
        citoyensActifs: (j['citoyensActifs'] as num).toInt(),
        delaiMoyenJours: (j['delaiMoyenJours'] as num?)?.toDouble(),
        ouvertsParCommune: (j['ouvertsParCommune'] as List)
            .map((e) => CommuneCompte((e as Map<String, dynamic>)['commune'] as String, (e['nombre'] as num).toInt()))
            .toList(),
        prioritaires: (j['prioritaires'] as List)
            .map((e) => AdminSignalement.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// Une ligne de la liste des citoyens.
class AdminCitoyen {
  final int id;
  final String prenom;
  final String nom;
  final String telephone;
  final String? email;
  final String? communeNom;
  final int points;
  final bool actif;
  final int nombreSignalements;

  AdminCitoyen({
    required this.id,
    required this.prenom,
    required this.nom,
    required this.telephone,
    this.email,
    this.communeNom,
    required this.points,
    required this.actif,
    required this.nombreSignalements,
  });

  factory AdminCitoyen.fromJson(Map<String, dynamic> j) => AdminCitoyen(
        id: (j['id'] as num).toInt(),
        prenom: j['prenom'] as String,
        nom: j['nom'] as String,
        telephone: j['telephone'] as String,
        email: j['email'] as String?,
        communeNom: j['communeNom'] as String?,
        points: (j['points'] as num).toInt(),
        actif: j['actif'] as bool,
        nombreSignalements: (j['nombreSignalements'] as num).toInt(),
      );
}
