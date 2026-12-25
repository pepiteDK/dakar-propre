import 'package:dio/dio.dart';

import '../config/api_config.dart';
import 'token_storage.dart';

/// Erreur lisible renvoyée par le backend : { status, message, erreurs }
class ApiException implements Exception {
  final int? status;
  final String message;
  final Map<String, String> erreursChamps;

  ApiException(this.status, this.message, [this.erreursChamps = const {}]);

  @override
  String toString() => message;
}

/// Client HTTP unique de l'appli.
/// L'intercepteur ajoute « Authorization: Bearer `jeton` » à CHAQUE requête,
/// et prévient l'appli si le serveur répond 401 (jeton expiré) → retour à la connexion.
class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  /// Appelé quand la session expire (branché par AuthProvider).
  void Function()? surSessionExpiree;

  late final Dio dio = Dio(BaseOptions(
    baseUrl: ApiConfig.baseUrl,
    // 70 s : sur un serveur gratuit, le premier appel peut attendre le réveil du serveur
    connectTimeout: const Duration(seconds: 70),
    receiveTimeout: const Duration(seconds: 70),
  ))
    ..interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await TokenStorage.lire();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (e, handler) {
        final estConnexion = e.requestOptions.path.startsWith('/api/auth/');
        if (e.response?.statusCode == 401 && !estConnexion) {
          surSessionExpiree?.call();
        }
        handler.next(e);
      },
    ));

  /// Exécute un appel et transforme toute erreur Dio en ApiException avec un message en français.
  Future<T> appel<T>(Future<Response<dynamic>> Function(Dio dio) requete, T Function(dynamic data) lire) async {
    try {
      final reponse = await requete(dio);
      return lire(reponse.data);
    } on DioException catch (e) {
      throw _traduire(e);
    }
  }

  ApiException _traduire(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) {
      final champs = <String, String>{};
      if (data['erreurs'] is Map) {
        (data['erreurs'] as Map).forEach((k, v) => champs['$k'] = '$v');
      }
      return ApiException(e.response?.statusCode, data['message'].toString(), champs);
    }
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException(null, 'Le serveur met trop de temps à répondre. Réessaie.');
      case DioExceptionType.connectionError:
        return ApiException(null, 'Impossible de joindre le serveur. Vérifie ta connexion et que le backend est lancé.');
      default:
        return ApiException(e.response?.statusCode, 'Erreur inattendue (${e.response?.statusCode ?? 'réseau'}).');
    }
  }
}
