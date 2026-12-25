import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../models/admin.dart';
import '../../models/signalement.dart';
import '../../services/admin_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/communs.dart';
import 'traiter_signalement_page.dart';
import 'widgets_admin.dart';

/// A2 des maquettes : liste de TOUS les signalements, avec recherche, filtre par statut
/// et pagination (« Charger plus »). Du plus ancien au plus récent.
class AdminSignalementsPage extends StatefulWidget {
  final VoidCallback surModification;
  const AdminSignalementsPage({super.key, required this.surModification});

  @override
  State<AdminSignalementsPage> createState() => _AdminSignalementsPageState();
}

class _AdminSignalementsPageState extends State<AdminSignalementsPage> {
  final _service = AdminService();
  final _recherche = TextEditingController();
  Timer? _attenteFrappe;

  Statut? _filtre = Statut.signale; // par défaut : ce qui attend un traitement
  final List<AdminSignalement> _liste = [];
  int _page = 0;
  int _total = 0;
  bool _aUneSuite = false;
  bool _chargement = true;
  bool _chargementSuite = false;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _attenteFrappe?.cancel();
    _recherche.dispose();
    super.dispose();
  }

  /// Recharge depuis la page 0 (nouveau filtre, nouvelle recherche, actualisation).
  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final r = await _service.signalements(statut: _filtre, recherche: _recherche.text, page: 0);
      if (!mounted) return;
      setState(() {
        _liste
          ..clear()
          ..addAll(r.contenu);
        _page = 0;
        _total = r.totalElements;
        _aUneSuite = r.aUneSuite;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _chargerSuite() async {
    setState(() => _chargementSuite = true);
    try {
      final r = await _service.signalements(statut: _filtre, recherche: _recherche.text, page: _page + 1);
      if (!mounted) return;
      setState(() {
        _liste.addAll(r.contenu);
        _page = r.page;
        _aUneSuite = r.aUneSuite;
      });
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _chargementSuite = false);
    }
  }

  /// On attend que l'admin arrête de taper (0,4 s) avant d'interroger le serveur.
  void _surFrappe(String _) {
    _attenteFrappe?.cancel();
    _attenteFrappe = Timer(const Duration(milliseconds: 400), _charger);
  }

  Future<void> _ouvrir(AdminSignalement s) async {
    final modifie = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => TraiterSignalementPage(id: s.id)),
    );
    if (modifie == true) widget.surModification();
  }

  @override
  Widget build(BuildContext context) {
    final filtres = <(String, Statut?)>[('Tous', null), ...Statut.values.map((s) => (s.libelle, s))];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: TextField(
            controller: _recherche,
            onChanged: _surFrappe,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Rechercher : référence, repère, description…',
              prefixIcon: const Icon(Icons.search),
              fillColor: Colors.white,
              suffixIcon: _recherche.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Effacer',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _recherche.clear();
                        _charger();
                      },
                    ),
            ),
          ),
        ),
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: filtres.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final f = filtres[i];
              final actif = f.$2 == _filtre;
              return ChoiceChip(
                label: Text(f.$1),
                selected: actif,
                showCheckmark: false,
                selectedColor: Couleurs.encre,
                labelStyle: TextStyle(
                    color: actif ? Colors.white : Couleurs.encre, fontWeight: actif ? FontWeight.w700 : FontWeight.w500),
                onSelected: (_) {
                  setState(() => _filtre = f.$2);
                  _charger();
                },
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 6),
          child: Text(
            _chargement ? 'Chargement…' : '$_total signalement${_total > 1 ? 's' : ''} · du plus ancien au plus récent',
            style: const TextStyle(fontSize: 12.5, color: Couleurs.texteDoux),
          ),
        ),
        Expanded(
          child: EtatChargement(
            chargement: _chargement && _liste.isEmpty,
            erreur: _erreur,
            reessayer: _charger,
            enfant: RefreshIndicator(
              onRefresh: _charger,
              child: _liste.isEmpty
                  ? ListView(children: const [
                      SizedBox(height: 80),
                      Center(child: Text('Aucun signalement.', style: TextStyle(color: Couleurs.texteDoux))),
                    ])
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: _liste.length + (_aUneSuite ? 1 : 0),
                      itemBuilder: (_, i) {
                        if (i == _liste.length) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: OutlinedButton(
                              onPressed: _chargementSuite ? null : _chargerSuite,
                              child: Text(_chargementSuite ? 'Chargement…' : 'Charger plus'),
                            ),
                          );
                        }
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: LigneAdminSignalement(_liste[i], onTap: () => _ouvrir(_liste[i])),
                        );
                      },
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
