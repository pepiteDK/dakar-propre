import 'package:flutter/foundation.dart' show kIsWeb;

/// Adresse du backend Spring Boot.
///
///   • Version EN LIGNE (APK final) : on la donne au moment de la compilation
///       flutter build apk --release --dart-define=API_URL=https://dakar-propre-api.onrender.com
///   • Version LOCALE (rien à préciser) :
///       - navigateur (Chrome/Edge)            → http://localhost:8080
///       - téléphone branché en USB            → http://localhost:8080
///         (avec « adb reverse tcp:8080 tcp:8080 », le téléphone joint le PC par le câble)
///       - émulateur : remplacer par http://10.0.2.2:8080
class ApiConfig {
  /// Vide si on n'a pas passé --dart-define=API_URL=…
  static const String _adresseEnLigne = String.fromEnvironment('API_URL');

  static const String _adresseLocale = 'http://localhost:8080';

  static String get baseUrl {
    if (_adresseEnLigne.isNotEmpty) return _adresseEnLigne;
    return kIsWeb ? 'http://localhost:8080' : _adresseLocale;
  }

  /// true si l'appli parle au serveur en ligne (Render)
  static bool get enLigne => _adresseEnLigne.isNotEmpty;

  /// Transforme « /uploads/signalements/xxx.jpg » en adresse complète pour Image.network.
  /// Les photos Cloudinary ont déjà une adresse complète (https://…) : on les garde telles quelles.
  static String urlComplete(String chemin) =>
      chemin.startsWith('http') ? chemin : '$baseUrl$chemin';
}
