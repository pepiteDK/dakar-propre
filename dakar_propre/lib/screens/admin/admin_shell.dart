import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/communs.dart';
import 'admin_carte_page.dart';
import 'admin_citoyens_page.dart';
import 'admin_signalements_page.dart';
import 'tableau_de_bord_page.dart';

/// Cadre de l'interface ADMINISTRATEUR : Tableau, Signalements, Carte, Citoyens.
class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _onglet = 0;
  int _version = 0; // augmente après un traitement → tous les écrans se rechargent

  static const _titres = ['Tableau de bord', 'Signalements', 'Carte des signalements', 'Citoyens'];

  void _apresModification() => setState(() => _version++);

  Future<void> _deconnecter() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Se déconnecter ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Se déconnecter')),
        ],
      ),
    );
    if (ok == true && mounted) context.read<AuthProvider>().deconnecter();
  }

  @override
  Widget build(BuildContext context) {
    final u = context.watch<AuthProvider>().utilisateur!;
    final pages = <Widget>[
      TableauDeBordPage(
        key: ValueKey('tdb$_version'),
        surModification: _apresModification,
        surVoirTout: () => setState(() => _onglet = 1),
      ),
      AdminSignalementsPage(key: ValueKey('liste$_version'), surModification: _apresModification),
      AdminCartePage(key: ValueKey('carte$_version'), surModification: _apresModification),
      AdminCitoyensPage(key: ValueKey('citoyens$_version')),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Couleurs.encre,
        foregroundColor: Colors.white,
        titleTextStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('ESPACE ADMIN',
                style: TextStyle(fontSize: 11, letterSpacing: 1, color: Couleurs.orange, fontWeight: FontWeight.w800)),
            Text(_titres[_onglet]),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Center(child: Text(u.prenom, style: const TextStyle(color: Color(0xFFB9CCC1)))),
          ),
          IconButton(tooltip: 'Se déconnecter', icon: const Icon(Icons.logout), onPressed: _deconnecter),
        ],
      ),
      body: SafeArea(child: LargeurMobile(child: IndexedStack(index: _onglet, children: pages))),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _onglet,
        onDestinationSelected: (i) => setState(() => _onglet = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Tableau'),
          NavigationDestination(icon: Icon(Icons.list_alt_outlined), selectedIcon: Icon(Icons.list_alt), label: 'Signalements'),
          NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map), label: 'Carte'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Citoyens'),
        ],
      ),
    );
  }
}
