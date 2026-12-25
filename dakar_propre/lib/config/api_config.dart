import 'package:flutter/foundation.dart' show kIsWeb;

/// Adresse du backend Spring Boot, choisie automatiquement :
///   • dans le navigateur (Chrome / Edge)  → http://localhost:8080
///   • dans l'émulateur Android Studio     → http://10.0.2.2:8080  (10.0.2.2 = « le PC » vu depuis l'émulateur)
///
/// Pour un VRAI téléphone (même Wi-Fi) ou le serveur en ligne, remplace l'adresse Android
/// par http://192.168.x.x:8080 (IP du PC, commande ipconfig) ou par l'adresse https du serveur.
class ApiConfig {
  static const String _adresseAndroid = 'http://localhost:8080';
  static const String _adresseNavigateur = 'http://localhost:8080';

  static String get baseUrl => kIsWeb ? _adresseNavigateur : _adresseAndroid;

  /// Transforme « /uploads/signalements/xxx.jpg » en adresse complète pour Image.network.
  static String urlComplete(String chemin) =>
      chemin.startsWith('http') ? chemin : '$baseUrl$chemin';
}
