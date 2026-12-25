import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/token_storage.dart';
import '../models/utilisateur.dart';
import '../services/auth_service.dart';

enum EtatSession { chargement, deconnecte, connecte }

/// État de connexion partagé par toute l'appli (Provider).
/// Quand il change, main.dart affiche automatiquement le bon écran :
/// connexion, interface citoyen ou interface admin.
class AuthProvider extends ChangeNotifier {
  final AuthService _service = AuthService();

  EtatSession etat = EtatSession.chargement;
  Utilisateur? utilisateur;

  AuthProvider() {
    // Jeton expiré pendant l'utilisation → retour à l'écran de connexion
    ApiClient.instance.surSessionExpiree = () => deconnecter();
  }

  /// Au lancement : un jeton est-il déjà rangé, et le serveur l'accepte-t-il encore ?
  Future<void> demarrer() async {
    final token = await TokenStorage.lire();
    if (token == null) {
      _changer(EtatSession.deconnecte, null);
      return;
    }
    try {
      _changer(EtatSession.connecte, await _service.moi());
    } on ApiException catch (e) {
      if (e.status == 401 || e.status == 403) await TokenStorage.effacer();
      _changer(EtatSession.deconnecte, null);
    }
  }

  Future<void> connecter(String telephone, String motDePasse) async {
    final session = await _service.connexion(telephone, motDePasse);
    await TokenStorage.enregistrer(session.token);
    _changer(EtatSession.connecte, session.utilisateur);
  }

  Future<void> inscrire({
    required String prenom,
    required String nom,
    required String telephone,
    String? email,
    int? communeId,
    required String motDePasse,
  }) async {
    final session = await _service.inscription(
      prenom: prenom, nom: nom, telephone: telephone, email: email,
      communeId: communeId, motDePasse: motDePasse,
    );
    await TokenStorage.enregistrer(session.token);
    _changer(EtatSession.connecte, session.utilisateur);
  }

  /// Met à jour l'utilisateur (ex. nouveaux points) sans changer d'écran.
  void majUtilisateur(Utilisateur u) {
    utilisateur = u;
    notifyListeners();
  }

  Future<void> deconnecter() async {
    await TokenStorage.effacer();
    _changer(EtatSession.deconnecte, null);
  }

  void _changer(EtatSession nouvelEtat, Utilisateur? u) {
    etat = nouvelEtat;
    utilisateur = u;
    notifyListeners();
  }
}
