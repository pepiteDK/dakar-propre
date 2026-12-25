import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import '../core/api_client.dart';
import '../models/profil.dart';
import '../models/signalement.dart';

/// Appels réseau de la partie CITOYEN : signalements, notifications, profil.
class SignalementService {
  final _api = ApiClient.instance;

  // ------------------------------------------------------------ Signalements

  Future<List<SignalementResume>> mesSignalements({Statut? statut}) => _api.appel(
        (dio) => dio.get('/api/signalements/mes',
            queryParameters: statut == null ? null : {'statut': statut.code}),
        (data) => (data as List).map((e) => SignalementResume.fromJson(e as Map<String, dynamic>)).toList(),
      );

  Future<Statistiques> statistiques() => _api.appel(
        (dio) => dio.get('/api/signalements/mes/statistiques'),
        (data) => Statistiques.fromJson(data as Map<String, dynamic>),
      );

  Future<SignalementDetail> detail(int id) => _api.appel(
        (dio) => dio.get('/api/signalements/$id'),
        (data) => SignalementDetail.fromJson(data as Map<String, dynamic>),
      );

  /// Envoie le formulaire « Nouveau signalement » (multipart : champs + 1 à 3 photos).
  Future<SignalementDetail> creer({
    required TypeDechet typeDechet,
    required double latitude,
    required double longitude,
    int? precisionM,
    required bool positionGps,
    String? description,
    String? adresse,
    int? communeId,
    required List<XFile> photos,
  }) async {
    final fichiers = <MultipartFile>[];
    for (final photo in photos) {
      // readAsBytes marche partout (téléphone ET navigateur)
      fichiers.add(MultipartFile.fromBytes(
        await photo.readAsBytes(),
        filename: photo.name,
        contentType: _typeImage(photo.name),
      ));
    }

    final formulaire = FormData.fromMap({
      'typeDechet': typeDechet.code,
      'latitude': latitude.toStringAsFixed(6),
      'longitude': longitude.toStringAsFixed(6),
      'sourcePosition': positionGps ? 'GPS' : 'MANUELLE',
      if (positionGps && precisionM != null) 'precisionM': precisionM.toString(),
      if (description != null && description.isNotEmpty) 'description': description,
      if (adresse != null && adresse.isNotEmpty) 'adresse': adresse,
      if (communeId != null) 'communeId': communeId.toString(),
      'photos': fichiers, // même nom « photos » pour chaque fichier, comme attendu par Spring
    });

    return _api.appel(
      (dio) => dio.post('/api/signalements', data: formulaire),
      (data) => SignalementDetail.fromJson(data as Map<String, dynamic>),
    );
  }

  /// Le serveur n'accepte que JPEG, PNG et WebP : on annonce le bon type.
  DioMediaType _typeImage(String nom) {
    final n = nom.toLowerCase();
    if (n.endsWith('.png')) return DioMediaType('image', 'png');
    if (n.endsWith('.webp')) return DioMediaType('image', 'webp');
    return DioMediaType('image', 'jpeg');
  }

  // ------------------------------------------------------------ Notifications

  /// Renvoie (nombre de non lues, liste).
  Future<(int, List<AppNotification>)> notifications() => _api.appel(
        (dio) => dio.get('/api/notifications'),
        (data) {
          final m = data as Map<String, dynamic>;
          final liste = (m['notifications'] as List)
              .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
              .toList();
          return ((m['nonLues'] as num).toInt(), liste);
        },
      );

  Future<int> nombreNonLues() => _api.appel(
        (dio) => dio.get('/api/notifications/non-lues'),
        (data) => ((data as Map<String, dynamic>)['nonLues'] as num).toInt(),
      );

  Future<void> marquerLue(int id) => _api.appel((dio) => dio.patch('/api/notifications/$id/lue'), (_) {});

  Future<void> toutLire() => _api.appel((dio) => dio.patch('/api/notifications/tout-lire'), (_) {});

  // ------------------------------------------------------------ Profil

  Future<Profil> profil() => _api.appel(
        (dio) => dio.get('/api/profil'),
        (data) => Profil.fromJson(data as Map<String, dynamic>),
      );

  Future<Classement> classement() => _api.appel(
        (dio) => dio.get('/api/profil/classement'),
        (data) => Classement.fromJson(data as Map<String, dynamic>),
      );
}
