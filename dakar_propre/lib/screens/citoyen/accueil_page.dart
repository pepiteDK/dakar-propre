import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../models/profil.dart';
import '../../models/signalement.dart';
import '../../providers/auth_provider.dart';
import '../../services/signalement_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/communs.dart';
import 'detail_signalement_page.dart';

/// Écran 3 des maquettes : bonjour, points, carte de mes signalements, compteurs, dernier signalement.
class AccueilPage extends StatefulWidget {
  final VoidCallback surSignaler;
  final VoidCallback surVoirTout;
  const AccueilPage({super.key, required this.surSignaler, required this.surVoirTout});

  @override
  State<AccueilPage> createState() => _AccueilPageState();
}

class _AccueilPageState extends State<AccueilPage> {
  final _service = SignalementService();
  bool _chargement = true;
  String? _erreur;
  Profil? _profil;
  List<SignalementResume> _signalements = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = _profil == null;
      _erreur = null;
    });
    try {
      // Les deux appels partent en même temps
      final resultats = await Future.wait([_service.profil(), _service.mesSignalements()]);
      if (!mounted) return;
      final profil = resultats[0] as Profil;
      context.read<AuthProvider>().majUtilisateur(profil.utilisateur); // points à jour partout
      setState(() {
        _profil = profil;
        _signalements = resultats[1] as List<SignalementResume>;
      });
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
      enfant: _profil == null ? const SizedBox() : RefreshIndicator(onRefresh: _charger, child: _contenu()),
    );
  }

  Widget _contenu() {
    final p = _profil!;
    final u = p.utilisateur;
    final stats = p.statistiques;
    final dernier = _signalements.isEmpty ? null : _signalements.first;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      children: [
        // En-tête : bonjour + points
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Bonjour,', style: TextStyle(color: Couleurs.texteDoux)),
                  Text('${u.prenom} ${u.nom}',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(color: const Color(0xFFFFF1DC), borderRadius: BorderRadius.circular(20)),
              child: Row(children: [
                const Icon(Icons.star_rounded, color: Color(0xFF7A4300), size: 20),
                const SizedBox(width: 4),
                Text('${u.points} pts',
                    style: const TextStyle(color: Color(0xFF7A4300), fontWeight: FontWeight.w800)),
              ]),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _carte(),
        const SizedBox(height: 16),
        SizedBox(
          height: 58,
          child: FilledButton.icon(
            onPressed: widget.surSignaler,
            icon: const Icon(Icons.photo_camera_outlined),
            label: const Text('Signaler un dépôt sauvage', style: TextStyle(fontSize: 16.5)),
          ),
        ),
        const SizedBox(height: 16),
        Row(children: [
          _Compteur(valeur: stats.total, libelle: 'Signalements', couleur: Couleurs.encre),
          const SizedBox(width: 10),
          _Compteur(valeur: stats.enCours, libelle: 'En cours', couleur: Couleurs.enCoursTexte),
          const SizedBox(width: 10),
          _Compteur(valeur: stats.nettoyes, libelle: 'Nettoyés', couleur: Couleurs.nettoyeTexte),
        ]),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Dernier signalement', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            if (dernier != null) TextButton(onPressed: widget.surVoirTout, child: const Text('Tout voir')),
          ],
        ),
        const SizedBox(height: 6),
        if (dernier == null)
          const Carte(
            child: Text("Tu n'as encore rien signalé. Touche « Signaler un dépôt sauvage » pour commencer.",
                style: TextStyle(color: Couleurs.texteDoux)),
          )
        else
          LigneSignalement(dernier, onTap: () => _ouvrir(dernier.id)),
      ],
    );
  }

  /// Carte avec un point par signalement (couleur = statut).
  Widget _carte() {
    final points = _signalements
        .where((s) => s.latitude != null && s.longitude != null)
        .map((s) => (LatLng(s.latitude!, s.longitude!), s))
        .toList();
    final centre = points.isEmpty ? centreDakar : points.first.$1;

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 220,
        child: Stack(
          children: [
            FlutterMap(
              options: MapOptions(initialCenter: centre, initialZoom: 12.5),
              children: [
                fondDeCarte(),
                MarkerLayer(
                  markers: points
                      .map((p) => Marker(
                            point: p.$1,
                            width: 26,
                            height: 26,
                            child: GestureDetector(
                              onTap: () => _ouvrir(p.$2.id),
                              child: marqueurStatut(p.$1, p.$2.statut).child,
                            ),
                          ))
                      .toList(),
                ),
              ],
            ),
            // Légende des couleurs
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                child: Wrap(
                  spacing: 14,
                  runSpacing: 4,
                  children: Statut.values
                      .map((s) => Row(mainAxisSize: MainAxisSize.min, children: [
                            Container(width: 10, height: 10, decoration: BoxDecoration(color: s.point, shape: BoxShape.circle)),
                            const SizedBox(width: 6),
                            Text(s.libelle, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          ]))
                      .toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _ouvrir(int id) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => DetailSignalementPage(id: id)));
    _charger();
  }
}

class _Compteur extends StatelessWidget {
  final int valeur;
  final String libelle;
  final Color couleur;
  const _Compteur({required this.valeur, required this.libelle, required this.couleur});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Carte(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$valeur', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: couleur)),
            Text(libelle, style: const TextStyle(fontSize: 12, color: Couleurs.texteDoux)),
          ],
        ),
      ),
    );
  }
}
