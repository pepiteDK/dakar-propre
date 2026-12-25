import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../models/admin.dart';
import '../../models/signalement.dart';
import '../../services/admin_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/communs.dart';
import 'traiter_signalement_page.dart';
import 'widgets_admin.dart';

/// A1 des maquettes : compteurs, délai moyen, communes les plus touchées, signalements prioritaires.
class TableauDeBordPage extends StatefulWidget {
  final VoidCallback surModification;
  final VoidCallback surVoirTout;
  const TableauDeBordPage({super.key, required this.surModification, required this.surVoirTout});

  @override
  State<TableauDeBordPage> createState() => _TableauDeBordPageState();
}

class _TableauDeBordPageState extends State<TableauDeBordPage> {
  final _service = AdminService();
  TableauDeBord? _tdb;
  bool _chargement = true;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = _tdb == null;
      _erreur = null;
    });
    try {
      final t = await _service.tableauDeBord();
      if (mounted) setState(() => _tdb = t);
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return EtatChargement(
      chargement: _chargement,
      erreur: _erreur,
      reessayer: _charger,
      enfant: _tdb == null ? const SizedBox() : RefreshIndicator(onRefresh: _charger, child: _contenu(_tdb!)),
    );
  }

  Widget _contenu(TableauDeBord t) {
    final maxCommune = t.ouvertsParCommune.isEmpty
        ? 1
        : t.ouvertsParCommune.map((c) => c.nombre).reduce((a, b) => a > b ? a : b);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        // Compteurs par statut (2 × 2)
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.9,
          children: [
            _Kpi(libelle: 'À traiter (Signalé)', valeur: '${t.signales}', statut: Statut.signale),
            _Kpi(libelle: 'En cours', valeur: '${t.enCours}', statut: Statut.enCours),
            _Kpi(libelle: 'Nettoyés ce mois', valeur: '${t.nettoyesCeMois}', statut: Statut.nettoye),
            _Kpi(libelle: 'Rejetés', valeur: '${t.rejetes}', statut: Statut.rejete),
          ],
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: Carte(
              child: _LigneInfo(
                icone: Icons.timer_outlined,
                libelle: 'Délai moyen de nettoyage',
                valeur: t.delaiMoyenJours == null ? '—' : '${t.delaiMoyenJours!.toStringAsFixed(1)} j',
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Carte(
              child: _LigneInfo(icone: Icons.people_outline, libelle: 'Citoyens actifs', valeur: '${t.citoyensActifs}'),
            ),
          ),
        ]),
        const SizedBox(height: 16),
        // Communes avec le plus de dépôts à traiter (barres horizontales)
        Carte(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Dépôts à traiter par commune', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              if (t.ouvertsParCommune.isEmpty)
                const Text('Aucun dépôt en attente. Bravo !', style: TextStyle(color: Couleurs.texteDoux))
              else
                ...t.ouvertsParCommune.map((c) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(children: [
                        SizedBox(
                          width: 118,
                          child: Text(c.commune, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, color: Color(0xFF3F5247))),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: c.nombre / maxCommune,
                              minHeight: 12,
                              backgroundColor: const Color(0xFFEEF1EC),
                              color: Couleurs.vert,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 30,
                          child: Text('${c.nombre}', textAlign: TextAlign.right,
                              style: const TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ]),
                    )),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('À traiter en priorité', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            TextButton(onPressed: widget.surVoirTout, child: const Text('Tout voir')),
          ],
        ),
        const Text('Les plus anciens signalements encore en attente',
            style: TextStyle(fontSize: 12.5, color: Couleurs.texteDoux)),
        const SizedBox(height: 8),
        if (t.prioritaires.isEmpty)
          const Carte(child: Text('Aucun signalement en attente.', style: TextStyle(color: Couleurs.texteDoux)))
        else
          ...t.prioritaires.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: LigneAdminSignalement(s, onTap: () async {
                  final modifie = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (_) => TraiterSignalementPage(id: s.id)),
                  );
                  if (modifie == true) widget.surModification();
                }),
              )),
      ],
    );
  }
}

class _Kpi extends StatelessWidget {
  final String libelle;
  final String valeur;
  final Statut statut;
  const _Kpi({required this.libelle, required this.valeur, required this.statut});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border(top: BorderSide(color: statut.point, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(libelle, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: Couleurs.texteDoux)),
          Text(valeur, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: statut.texte)),
        ],
      ),
    );
  }
}

class _LigneInfo extends StatelessWidget {
  final IconData icone;
  final String libelle;
  final String valeur;
  const _LigneInfo({required this.icone, required this.libelle, required this.valeur});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icone, color: Couleurs.vert, size: 20),
        const SizedBox(height: 4),
        Text(valeur, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        Text(libelle, style: const TextStyle(fontSize: 12, color: Couleurs.texteDoux)),
      ],
    );
  }
}
