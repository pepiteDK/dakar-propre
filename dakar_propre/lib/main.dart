import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/auth/connexion_page.dart';
import 'screens/citoyen/citoyen_shell.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      // demarrer() vérifie s'il y a déjà un jeton valable (reste connecté 7 jours)
      create: (_) => AuthProvider()..demarrer(),
      child: const DakarPropreApp(),
    ),
  );
}

class DakarPropreApp extends StatelessWidget {
  const DakarPropreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dakar Propre',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.clair,
      home: const AiguillageSelonRole(),
    );
  }
}

/// Choisit l'écran selon la session : chargement, connexion, citoyen ou admin.
/// C'est ici que se joue « le rôle décide de l'interface ».
class AiguillageSelonRole extends StatelessWidget {
  const AiguillageSelonRole({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    switch (auth.etat) {
      case EtatSession.chargement:
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      case EtatSession.deconnecte:
        return const ConnexionPage();
      case EtatSession.connecte:
        return auth.utilisateur!.estAdmin ? const AdminShell() : const CitoyenShell();
    }
  }
}
