import '../core/api_client.dart';
import '../models/commune.dart';
import '../models/utilisateur.dart';

/// Résultat de la connexion / inscription : le jeton + l'utilisateur.
class SessionAuth {
  final String token;
  final Utilisateur utilisateur;
  SessionAuth(this.token, this.utilisateur);

  factory SessionAuth.fromJson(Map<String, dynamic> json) =>
      SessionAuth(json['token'] as String, Utilisateur.fromJson(json['utilisateur'] as Map<String, dynamic>));
}

/// Appels réseau liés au compte. Aucune logique d'écran ici.
class AuthService {
  final _api = ApiClient.instance;

  Future<SessionAuth> connexion(String telephone, String motDePasse) => _api.appel(
        (dio) => dio.post('/api/auth/connexion', data: {'telephone': telephone, 'motDePasse': motDePasse}),
        (data) => SessionAuth.fromJson(data as Map<String, dynamic>),
      );

  Future<SessionAuth> inscription({
    required String prenom,
    required String nom,
    required String telephone,
    String? email,
    int? communeId,
    required String motDePasse,
  }) =>
      _api.appel(
        (dio) => dio.post('/api/auth/inscription', data: {
          'prenom': prenom,
          'nom': nom,
          'telephone': telephone,
          'email': (email == null || email.isEmpty) ? null : email,
          'communeId': communeId,
          'motDePasse': motDePasse,
        }),
        (data) => SessionAuth.fromJson(data as Map<String, dynamic>),
      );

  /// Relit l'utilisateur connecté (au démarrage, pour savoir si le jeton est encore valable).
  Future<Utilisateur> moi() => _api.appel(
        (dio) => dio.get('/api/profil'),
        (data) => Utilisateur.fromJson((data as Map<String, dynamic>)['utilisateur'] as Map<String, dynamic>),
      );

  // ---------- Mot de passe oublié ----------

  /// Étape 1 : envoie un code par SMS. Renvoie le message du serveur.
  Future<String> demanderCode(String telephone) => _api.appel(
        (dio) => dio.post('/api/auth/mot-de-passe-oublie', data: {'telephone': telephone}),
        (data) => (data as Map<String, dynamic>)['message'] as String,
      );

  /// Étape 2 : vérifie le code à 6 chiffres. Renvoie le jeton à usage unique.
  Future<String> verifierCode(String telephone, String code) => _api.appel(
        (dio) => dio.post('/api/auth/verifier-code', data: {'telephone': telephone, 'code': code}),
        (data) => (data as Map<String, dynamic>)['jeton'] as String,
      );

  /// Étape 3 : enregistre le nouveau mot de passe.
  Future<String> reinitialiser(String jeton, String motDePasse) => _api.appel(
        (dio) => dio.post('/api/auth/reinitialiser', data: {'jeton': jeton, 'motDePasse': motDePasse}),
        (data) => (data as Map<String, dynamic>)['message'] as String,
      );

  Future<List<Commune>> communes() => _api.appel(
        (dio) => dio.get('/api/communes'),
        (data) => (data as List).map((c) => Commune.fromJson(c as Map<String, dynamic>)).toList(),
      );

  // ---------- Mon profil ----------

  /// Modifie prénom, nom, e-mail et commune. Renvoie l'utilisateur à jour.
  Future<Utilisateur> modifierProfil({
    required String prenom,
    required String nom,
    String? email,
    int? communeId,
  }) =>
      _api.appel(
        (dio) => dio.put('/api/profil', data: {
          'prenom': prenom,
          'nom': nom,
          'email': (email == null || email.isEmpty) ? null : email,
          'communeId': communeId,
        }),
        (data) => Utilisateur.fromJson(data as Map<String, dynamic>),
      );

  /// Change le mot de passe (l'ancien est vérifié par le serveur).
  Future<void> changerMotDePasse(String ancien, String nouveau) => _api.appel(
        (dio) => dio.put('/api/profil/mot-de-passe',
            data: {'ancienMotDePasse': ancien, 'nouveauMotDePasse': nouveau}),
        (_) {},
      );
}
