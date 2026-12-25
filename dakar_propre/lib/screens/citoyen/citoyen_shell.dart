import 'package:flutter/material.dart';

import '../../services/signalement_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/communs.dart';
import 'accueil_page.dart';
import 'mes_signalements_page.dart';
import 'notifications_page.dart';
import 'profil_page.dart';
import 'signaler_page.dart';

/// Cadre de l'interface CITOYEN : barre du bas (Accueil, Suivi, +, Alertes, Profil).
class CitoyenShell extends StatefulWidget {
  const CitoyenShell({super.key});

  @override
  State<CitoyenShell> createState() => _CitoyenShellState();
}

class _CitoyenShellState extends State<CitoyenShell> {
  final _service = SignalementService();
  int _onglet = 0;
  int _version = 0; // augmente après un nouveau signalement → les écrans se rechargent
  int _nonLues = 0;

  @override
  void initState() {
    super.initState();
    _majNonLues();
  }

  Future<void> _majNonLues() async {
    try {
      final n = await _service.nombreNonLues();
      if (mounted) setState(() => _nonLues = n);
    } catch (_) {/* pastille non mise à jour : pas grave */}
  }

  Future<void> _nouveauSignalement() async {
    final cree = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const SignalerPage()),
    );
    if (cree == true && mounted) {
      setState(() {
        _version++;
        _onglet = 1; // on montre directement le suivi
      });
      _majNonLues();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      AccueilPage(
        key: ValueKey('accueil$_version'),
        surSignaler: _nouveauSignalement,
        surVoirTout: () => setState(() => _onglet = 1),
      ),
      MesSignalementsPage(key: ValueKey('suivi$_version')),
      NotificationsPage(key: ValueKey('alertes$_version'), surChangement: _majNonLues),
      ProfilPage(key: ValueKey('profil$_version')),
    ];

    return Scaffold(
      body: SafeArea(child: LargeurMobile(child: IndexedStack(index: _onglet, children: pages))),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        tooltip: 'Nouveau signalement',
        backgroundColor: Couleurs.orange,
        foregroundColor: Couleurs.vertFonce,
        shape: const CircleBorder(),
        onPressed: _nouveauSignalement,
        child: const Icon(Icons.add, size: 30),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _onglet,
        onDestinationSelected: (i) {
          setState(() => _onglet = i);
          if (i == 2) _majNonLues();
        },
        destinations: [
          const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Accueil'),
          const NavigationDestination(icon: Icon(Icons.list_alt_outlined), selectedIcon: Icon(Icons.list_alt), label: 'Suivi'),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _nonLues > 0,
              label: Text('$_nonLues'),
              child: const Icon(Icons.notifications_outlined),
            ),
            selectedIcon: const Icon(Icons.notifications),
            label: 'Alertes',
          ),
          const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}
