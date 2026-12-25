import 'package:flutter/material.dart';

import '../core/format.dart';
import '../theme/app_theme.dart';

/// Les 3 statuts, avec leur libellé et leurs couleurs (les mêmes partout dans l'appli).
enum Statut {
  signale('SIGNALE', 'Signalé', Couleurs.signaleFond, Couleurs.signaleTexte, Couleurs.signalePoint),
  enCours('EN_COURS', 'En cours', Couleurs.enCoursFond, Couleurs.enCoursTexte, Couleurs.enCoursPoint),
  nettoye('NETTOYE', 'Nettoyé', Couleurs.nettoyeFond, Couleurs.nettoyeTexte, Couleurs.nettoyePoint),
  rejete('REJETE', 'Rejeté', Couleurs.rejeteFond, Couleurs.rejeteTexte, Couleurs.rejetePoint);

  final String code;
  final String libelle;
  final Color fond;
  final Color texte;
  final Color point;
  const Statut(this.code, this.libelle, this.fond, this.texte, this.point);

  static Statut depuis(String? code) =>
      Statut.values.firstWhere((s) => s.code == code, orElse: () => Statut.signale);
}

/// Les types de déchets (codes identiques à l'énumération Java TypeDechet).
enum TypeDechet {
  menagers('MENAGERS', 'Ménagers'),
  plastiques('PLASTIQUES', 'Plastiques'),
  gravats('GRAVATS', 'Gravats'),
  encombrants('ENCOMBRANTS', 'Encombrants'),
  autres('AUTRES', 'Autres');

  final String code;
  final String libelle;
  const TypeDechet(this.code, this.libelle);

  static TypeDechet depuis(String? code) =>
      TypeDechet.values.firstWhere((t) => t.code == code, orElse: () => TypeDechet.autres);
}

double? _decimal(dynamic v) => v == null ? null : (v as num).toDouble();

/// Une ligne de « Mes signalements » (SignalementResumeDto).
class SignalementResume {
  final int id;
  final String reference;
  final String? description;
  final TypeDechet typeDechet;
  final Statut statut;
  final String? adresse;
  final String? communeNom;
  final String? photoUrl;
  final int? pointsGagnes;
  final double? latitude;
  final double? longitude;
  final DateTime createdAt;

  SignalementResume({
    required this.id,
    required this.reference,
    this.description,
    required this.typeDechet,
    required this.statut,
    this.adresse,
    this.communeNom,
    this.photoUrl,
    this.pointsGagnes,
    this.latitude,
    this.longitude,
    required this.createdAt,
  });

  /// Titre affiché : le repère s'il existe, sinon le type de déchets.
  String get titre => (adresse != null && adresse!.isNotEmpty) ? adresse! : 'Déchets ${typeDechet.libelle.toLowerCase()}';

  factory SignalementResume.fromJson(Map<String, dynamic> j) => SignalementResume(
        id: (j['id'] as num).toInt(),
        reference: j['reference'] as String,
        description: j['description'] as String?,
        typeDechet: TypeDechet.depuis(j['typeDechet'] as String?),
        statut: Statut.depuis(j['statut'] as String?),
        adresse: j['adresse'] as String?,
        communeNom: j['communeNom'] as String?,
        photoUrl: j['photoUrl'] as String?,
        pointsGagnes: (j['pointsGagnes'] as num?)?.toInt(),
        latitude: _decimal(j['latitude']),
        longitude: _decimal(j['longitude']),
        createdAt: Format.lireDate(j['createdAt']),
      );
}

class EtapeHistorique {
  final Statut? ancien;
  final Statut nouveau;
  final String? commentaire;
  final DateTime date;

  EtapeHistorique({this.ancien, required this.nouveau, this.commentaire, required this.date});

  factory EtapeHistorique.fromJson(Map<String, dynamic> j) => EtapeHistorique(
        ancien: j['ancienStatut'] == null ? null : Statut.depuis(j['ancienStatut'] as String),
        nouveau: Statut.depuis(j['nouveauStatut'] as String),
        commentaire: j['commentaire'] as String?,
        date: Format.lireDate(j['date']),
      );
}

/// L'écran « Détail & suivi » (SignalementDetailDto).
class SignalementDetail {
  final int id;
  final String reference;
  final String? description;
  final TypeDechet typeDechet;
  final double latitude;
  final double longitude;
  final int? precisionM;
  final String sourcePosition; // GPS ou MANUELLE
  final String? adresse;
  final String? communeNom;
  final Statut statut;
  final List<String> photos;
  final List<EtapeHistorique> historique;
  final int? pointsGagnes;
  final DateTime createdAt;

  SignalementDetail({
    required this.id,
    required this.reference,
    this.description,
    required this.typeDechet,
    required this.latitude,
    required this.longitude,
    this.precisionM,
    required this.sourcePosition,
    this.adresse,
    this.communeNom,
    required this.statut,
    required this.photos,
    required this.historique,
    this.pointsGagnes,
    required this.createdAt,
  });

  String get titre => (adresse != null && adresse!.isNotEmpty) ? adresse! : 'Déchets ${typeDechet.libelle.toLowerCase()}';

  factory SignalementDetail.fromJson(Map<String, dynamic> j) => SignalementDetail(
        id: (j['id'] as num).toInt(),
        reference: j['reference'] as String,
        description: j['description'] as String?,
        typeDechet: TypeDechet.depuis(j['typeDechet'] as String?),
        latitude: (j['latitude'] as num).toDouble(),
        longitude: (j['longitude'] as num).toDouble(),
        precisionM: (j['precisionM'] as num?)?.toInt(),
        sourcePosition: j['sourcePosition'] as String,
        adresse: j['adresse'] as String?,
        communeNom: j['communeNom'] as String?,
        statut: Statut.depuis(j['statut'] as String?),
        photos: (j['photos'] as List).map((p) => p as String).toList(),
        historique: (j['historique'] as List)
            .map((h) => EtapeHistorique.fromJson(h as Map<String, dynamic>))
            .toList(),
        pointsGagnes: (j['pointsGagnes'] as num?)?.toInt(),
        createdAt: Format.lireDate(j['createdAt']),
      );
}

class Statistiques {
  final int total, signales, enCours, nettoyes, rejetes;
  Statistiques({required this.total, required this.signales, required this.enCours, required this.nettoyes, this.rejetes = 0});

  factory Statistiques.fromJson(Map<String, dynamic> j) => Statistiques(
        total: (j['total'] as num).toInt(),
        signales: (j['signales'] as num).toInt(),
        enCours: (j['enCours'] as num).toInt(),
        nettoyes: (j['nettoyes'] as num).toInt(),
        rejetes: (j['rejetes'] as num?)?.toInt() ?? 0,
      );
}
