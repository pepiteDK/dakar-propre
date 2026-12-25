import '../core/api_client.dart';
import '../models/admin.dart';
import '../models/signalement.dart';

/// Appels réseau de l'espace ADMINISTRATEUR (/api/admin/**, réservé au rôle ADMIN côté serveur).
class AdminService {
  final _api = ApiClient.instance;

  Future<TableauDeBord> tableauDeBord() => _api.appel(
        (dio) => dio.get('/api/admin/tableau-de-bord'),
        (data) => TableauDeBord.fromJson(data as Map<String, dynamic>),
      );

  Future<PageResultats<AdminSignalement>> signalements({
    Statut? statut,
    String? recherche,
    int page = 0,
    int taille = 20,
  }) =>
      _api.appel(
        (dio) => dio.get('/api/admin/signalements', queryParameters: {
          if (statut != null) 'statut': statut.code,
          if (recherche != null && recherche.trim().isNotEmpty) 'recherche': recherche.trim(),
          'page': page,
          'taille': taille,
        }),
        (data) => PageResultats.fromJson(data as Map<String, dynamic>, AdminSignalement.fromJson),
      );

  Future<List<PointCarte>> carte({bool inclureNettoyes = false}) => _api.appel(
        (dio) => dio.get('/api/admin/signalements/carte', queryParameters: {'inclureNettoyes': inclureNettoyes}),
        (data) => (data as List).map((e) => PointCarte.fromJson(e as Map<String, dynamic>)).toList(),
      );

  Future<AdminDetail> detail(int id) => _api.appel(
        (dio) => dio.get('/api/admin/signalements/$id'),
        (data) => AdminDetail.fromJson(data as Map<String, dynamic>),
      );

  /// Change le statut : historique + notification au citoyen + points si NETTOYE (tout fait par le serveur).
  Future<AdminDetail> changerStatut(int id, Statut statut, String? commentaire) => _api.appel(
        (dio) => dio.patch('/api/admin/signalements/$id/statut', data: {
          'statut': statut.code,
          if (commentaire != null && commentaire.trim().isNotEmpty) 'commentaire': commentaire.trim(),
        }),
        (data) => AdminDetail.fromJson(data as Map<String, dynamic>),
      );

  Future<PageResultats<AdminCitoyen>> citoyens({String? recherche, int page = 0}) => _api.appel(
        (dio) => dio.get('/api/admin/citoyens', queryParameters: {
          if (recherche != null && recherche.trim().isNotEmpty) 'recherche': recherche.trim(),
          'page': page,
          'taille': 30,
        }),
        (data) => PageResultats.fromJson(data as Map<String, dynamic>, AdminCitoyen.fromJson),
      );

  Future<void> activerCompte(int utilisateurId, bool actif) => _api.appel(
        (dio) => dio.patch('/api/admin/utilisateurs/$utilisateurId/actif', data: {'actif': actif}),
        (_) {},
      );

  Future<void> creerAdmin({
    required String prenom,
    required String nom,
    required String telephone,
    String? email,
    required String motDePasse,
  }) =>
      _api.appel(
        (dio) => dio.post('/api/admin/administrateurs', data: {
          'prenom': prenom,
          'nom': nom,
          'telephone': telephone,
          'email': (email == null || email.isEmpty) ? null : email,
          'motDePasse': motDePasse,
        }),
        (_) {},
      );
}
