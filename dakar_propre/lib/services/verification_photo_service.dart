import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image_picker/image_picker.dart';

/// Résultat du contrôle d'une photo avant l'envoi.
class ControlePhoto {
  final bool acceptee;
  final String? raison;
  const ControlePhoto.ok() : acceptee = true, raison = null;
  const ControlePhoto.refusee(this.raison) : acceptee = false;
}

/// Contrôle les photos SUR LE TÉLÉPHONE, avant l'envoi (rien ne part vers un service externe).
///
/// Règle : une photo de dépôt ne doit pas montrer de visage. Ça bloque les selfies et les photos
/// de personnes envoyées par malveillance, et ça protège la vie privée des passants.
///
/// Détection faite par Google ML Kit, hors ligne. Ce n'est pas un détecteur « d'ordures » :
/// reconnaître des déchets demanderait un modèle d'IA entraîné exprès (piste d'amélioration).
class VerificationPhotoService {
  static final FaceDetector _detecteur = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,
      // Un visage qui occupe au moins 8 % de la largeur de la photo : on ignore un passant minuscule au loin
      minFaceSize: 0.08,
    ),
  );

  static Future<ControlePhoto> verifier(XFile photo) async {
    if (kIsWeb) return const ControlePhoto.ok(); // ML Kit ne fonctionne que sur Android et iOS
    try {
      final visages = await _detecteur.processImage(InputImage.fromFilePath(photo.path));
      if (visages.isNotEmpty) {
        return ControlePhoto.refusee(visages.length == 1
            ? 'Un visage a été détecté sur la photo.'
            : '${visages.length} visages ont été détectés sur la photo.');
      }
      return const ControlePhoto.ok();
    } catch (_) {
      // Si le contrôle échoue (téléphone non compatible…), on n'empêche pas le signalement :
      // la modération de l'administrateur reste le dernier filet de sécurité.
      return const ControlePhoto.ok();
    }
  }
}
