import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../models/admin.dart';
import '../../models/signalement.dart';
import '../../services/admin_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/communs.dart';
import 'traiter_signalement_page.dart';

/// A4 des maquettes : tous les dépôts sur la carte. Touche un point pour le voir et le traiter.
class AdminCartePage extends StatefulWidget {
  final VoidCallback surModification;
  const AdminCartePage({super.key, required this.surModification});

  @override
  State<AdminCartePage> createState() => _AdminCartePageState();
}

class _AdminCartePageState extends State<AdminCartePage> {
  final _service = AdminService();
  List<PointCarte> _points = [];
  bool _inclureTermines = false;
  bool _chargement = true;
  String? _erreur;
  PointCarte? _choisi;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
      _choisi = null;
    });
    try {
      final p = await _service.carte(inclureNettoyes: _inclureTermines);
      if (mounted) setState(() => _points = p);
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _traiter(PointCarte p) async {
    final modifie = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => TraiterSignalementPage(id: p.id)),
    );
    if (modifie == true) widget.surModification();
  }

  @override
  Widget build(BuildContext context) {
    if (_erreur != null) {
      return EtatChargement(chargement: false, erreur: _erreur, reessayer: _charger, enfant: const SizedBox());
    }

    final nombres = {for (final s in Statut.values) s: _points.where((p) => p.statut == s).length};

    return Stack(
      children: [
        FlutterMap(
          options: MapOptions(
            initialCenter: centreDakar,
            initialZoom: 12,
            onTap: (_, _) => setState(() => _choisi = null),
          ),
          children: [
            fondDeCarte(),
            MarkerLayer(
              markers: _points.map((p) {
                final point = LatLng(p.latitude, p.longitude);
                final estChoisi = _choisi?.id == p.id;
                return Marker(
                  point: point,
                  width: estChoisi ? 34 : 24,
                  height: estChoisi ? 34 : 24,
                  child: GestureDetector(
                    onTap: () => setState(() => _choisi = p),
                    child: marqueurStatut(point, p.statut, taille: estChoisi ? 34 : 24).child,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
        // Bandeau du haut : compteurs + afficher les dépôts terminés
        Positioned(
          left: 12,
          right: 12,
          top: 12,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 8)],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    children: Statut.values
                        .where((s) => _inclureTermines || s == Statut.signale || s == Statut.enCours)
                        .map((s) => Row(mainAxisSize: MainAxisSize.min, children: [
                              Container(width: 10, height: 10, decoration: BoxDecoration(color: s.point, shape: BoxShape.circle)),
                              const SizedBox(width: 5),
                              Text('${s.libelle} ${nombres[s]}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                            ]))
                        .toList(),
                  ),
                ),
                if (_chargement)
                  const Padding(
                    padding: EdgeInsets.all(10),
                    child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  ),
                IconButton(
                  tooltip: _inclureTermines ? 'Masquer les dépôts terminés' : 'Afficher aussi les dépôts terminés',
                  icon: Icon(_inclureTermines ? Icons.visibility : Icons.visibility_off_outlined),
                  onPressed: () {
                    setState(() => _inclureTermines = !_inclureTermines);
                    _charger();
                  },
                ),
              ],
            ),
          ),
        ),
        // Fiche du dépôt choisi
        if (_choisi != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: Material(
              color: Colors.white,
              elevation: 6,
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${_choisi!.reference} · ${_choisi!.typeDechet.libelle}',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          Text('Signalé ${Format.date(_choisi!.createdAt).toLowerCase()}',
                              style: const TextStyle(fontSize: 13, color: Couleurs.texteDoux)),
                        ]),
                      ),
                      BadgeStatut(_choisi!.statut),
                    ]),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => _traiter(_choisi!),
                      icon: const Icon(Icons.assignment_turned_in_outlined),
                      label: const Text('Ouvrir et traiter'),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
