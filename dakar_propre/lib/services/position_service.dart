import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';

/// Résultat d'une demande de position.
enum EtatPosition { ok, serviceDesactive, refusee, refuseeDefinitivement, erreur }

class ResultatPosition {
  final EtatPosition etat;
  final Position? position;
  ResultatPosition(this.etat, [this.position]);
}

/// Position GPS demandée UNIQUEMENT au moment d'un signalement (jamais en continu).
/// Si l'utilisateur refuse, l'appli propose de placer l'épingle sur la carte.
class PositionService {
  static Future<ResultatPosition> positionActuelle() async {
    try {
      // 1. Le GPS du téléphone est-il allumé ?
      if (!await Geolocator.isLocationServiceEnabled()) {
        return ResultatPosition(EtatPosition.serviceDesactive);
      }

      // 2. L'appli a-t-elle le droit ? Sinon on le demande (fenêtre Android).
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return ResultatPosition(EtatPosition.refusee);
      }
      if (permission == LocationPermission.deniedForever) {
        return ResultatPosition(EtatPosition.refuseeDefinitivement);
      }

      // 3. On lit la position (20 secondes maximum)
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return ResultatPosition(EtatPosition.ok, position);
    } catch (_) {
      return ResultatPosition(EtatPosition.erreur);
    }
  }

  /// Ouvre les réglages : du GPS si désactivé, de l'appli si l'autorisation est bloquée.
  static Future<void> ouvrirReglages(EtatPosition etat) async {
    if (kIsWeb) return; // impossible depuis un navigateur
    if (etat == EtatPosition.serviceDesactive) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }
}
