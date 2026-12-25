import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../models/signalement.dart';
import '../../services/signalement_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/communs.dart';
import 'detail_signalement_page.dart';

/// Écran 5 des maquettes : la liste, avec un filtre Tous / Signalé / En cours / Nettoyé.
class MesSignalementsPage extends StatefulWidget {
  const MesSignalementsPage({super.key});

  @override
  State<MesSignalementsPage> createState() => _MesSignalementsPageState();
}

class _MesSignalementsPageState extends State<MesSignalementsPage> {
  final _service = SignalementService();
  Statut? _filtre; // null = Tous
  bool _chargement = true;
  String? _erreur;
  List<SignalementResume> _liste = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = _liste.isEmpty;
      _erreur = null;
    });
    try {
      // Le filtre est appliqué par le serveur (?statut=EN_COURS)
      final liste = await _service.mesSignalements(statut: _filtre);
      if (mounted) setState(() => _liste = liste);
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  void _choisirFiltre(Statut? s) {
    setState(() {
      _filtre = s;
      _liste = [];
    });
    _charger();
  }

  @override
  Widget build(BuildContext context) {
    final filtres = <(String, Statut?)>[
      ('Tous', null),
      ...Statut.values.map((s) => (s.libelle, s)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Text('Mes signalements', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        ),
        // Filtres (défilent horizontalement : Tous, Signalé, En cours, Nettoyé, Rejeté)
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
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
                onSelected: (_) => _choisirFiltre(f.$2),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: EtatChargement(
            chargement: _chargement,
            erreur: _erreur,
            reessayer: _charger,
            enfant: RefreshIndicator(
              onRefresh: _charger,
              child: _liste.isEmpty
                  ? ListView(children: [
                      const SizedBox(height: 80),
                      Center(
                        child: Text(
                          _filtre == null ? 'Aucun signalement pour le moment.' : 'Aucun signalement « ${_filtre!.libelle} ».',
                          style: const TextStyle(color: Couleurs.texteDoux),
                        ),
                      ),
                    ])
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                      itemCount: _liste.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => LigneSignalement(_liste[i], onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => DetailSignalementPage(id: _liste[i].id)),
                        );
                        _charger();
                      }),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
