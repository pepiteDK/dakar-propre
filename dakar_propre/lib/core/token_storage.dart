import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Coffre sécurisé du téléphone (Keystore Android) où l'on range le jeton JWT.
/// Le jeton survit à la fermeture de l'appli : l'utilisateur reste connecté 7 jours.
class TokenStorage {
  static const _cle = 'jwt_token';
  static const FlutterSecureStorage _coffre = FlutterSecureStorage();

  static Future<void> enregistrer(String token) => _coffre.write(key: _cle, value: token);

  static Future<String?> lire() => _coffre.read(key: _cle);

  static Future<void> effacer() => _coffre.delete(key: _cle);
}
