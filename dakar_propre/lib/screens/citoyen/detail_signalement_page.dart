import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../models/signalement.dart';
import '../../services/signalement_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/communs.dart';

/// Écran 6 des maquettes : photos, infos, petite carte et suivi étape par étape.
class DetailSignalementPage extends StatefulWidget {
  final int id;
  const DetailSignalementPage({super.key, required this.id});

  @override
  State<DetailSignalementPage> createState() => _DetailSignalementPageState();
}

class _DetailSignalementPageState extends State<DetailSignalementPage> {
  final _service = SignalementService();
  SignalementDetail? _s;
  String? _erreur;
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = _s == null;
      _erreur = null;
    });
    try {
      final s = await _service.detail(widget.id);
      if (mounted) setState(() => _s = s);
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.white, title: Text(_s?.reference ?? 'Signalement')),
      body: SafeArea(
        child: LargeurMobile(
          child: EtatChargement(
            chargement: _chargement,
            erreur: _erreur,
            reessayer: _charger,
            enfant: _s == null ? const SizedBox() : RefreshIndicator(onRefresh: _charger, child: _contenu(_s!)),
          ),
        ),
      ),
    );
  }

  Widget _contenu(SignalementDetail s) {
    final point = LatLng(s.latitude, s.longitude);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        // Photos (on fait défiler si plusieurs)
        SizedBox(
          height: 220,
          child: PageView(
            children: (s.photos.isEmpty ? <String?>[null] : s.photos)
                .map((p) => Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: PhotoServeur(p, rayon: BorderRadius.circular(20)),
                    ))
                .toList(),
          ),
        ),
        if (s.photos.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('${s.photos.length} photos · fais glisser',
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Couleurs.texteDoux)),
          ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text('${s.typeDechet.libelle} · signalé le ${Format.dateHeure(s.createdAt)}',
                  style: const TextStyle(fontSize: 13, color: Couleurs.texteDoux)),
            ),
            BadgeStatut(s.statut),
          ],
        ),
        const SizedBox(height: 6),
        Text(s.titre, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        if (s.description != null && s.description!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(s.description!, style: const TextStyle(fontSize: 15, height: 1.45, color: Color(0xFF3F5247))),
        ],
        const SizedBox(height: 14),
        // Petite carte non interactive
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 150,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: point,
                initialZoom: 16,
                interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
              ),
              children: [fondDeCarte(), MarkerLayer(markers: [marqueurStatut(point, s.statut, taille: 26)])],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Icon(s.sourcePosition == 'GPS' ? Icons.my_location : Icons.push_pin_outlined, size: 16, color: Couleurs.vert),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '${s.communeNom ?? 'Commune non précisée'} · '
              '${s.sourcePosition == 'GPS' ? 'GPS ±${s.precisionM ?? '?'} m' : 'placée sur la carte'}',
              style: const TextStyle(fontSize: 13, color: Couleurs.texteDoux),
            ),
          ),
        ]),
        if (s.pointsGagnes != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFFFF1DC), borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              const Icon(Icons.star_rounded, color: Color(0xFF7A4300)),
              const SizedBox(width: 8),
              Text('+${s.pointsGagnes} points gagnés grâce à ce signalement',
                  style: const TextStyle(color: Color(0xFF7A4300), fontWeight: FontWeight.w700)),
            ]),
          ),
        ],
        const SizedBox(height: 20),
        const Text('Suivi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        ..._suivi(s),
      ],
    );
  }

  /// Frise : les étapes passées (avec date et message de la mairie), puis les étapes à venir.
  List<Widget> _suivi(SignalementDetail s) {
    final lignes = <Widget>[];
    for (final h in s.historique) {
      lignes.add(_Etape(
        couleur: h.nouveau.point,
        faite: true,
        titre: h.nouveau.libelle,
        sousTitre: Format.dateHeure(h.date),
        commentaire: h.commentaire,
      ));
    }
    // Étapes encore à venir
    final aVenir = switch (s.statut) {
      Statut.signale => [Statut.enCours, Statut.nettoye],
      Statut.enCours => [Statut.nettoye],
      Statut.nettoye || Statut.rejete => <Statut>[],
    };
    for (final st in aVenir) {
      lignes.add(_Etape(
        couleur: Couleurs.bordure,
        faite: false,
        titre: st.libelle,
        sousTitre: st == Statut.nettoye ? '+10 points dès la validation' : 'En attente de la mairie',
      ));
    }
    return lignes;
  }
}

class _Etape extends StatelessWidget {
  final Color couleur;
  final bool faite;
  final String titre;
  final String sousTitre;
  final String? commentaire;
  const _Etape({required this.couleur, required this.faite, required this.titre, required this.sousTitre, this.commentaire});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: faite ? couleur : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: couleur, width: 2),
              ),
              child: faite ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
            ),
            Expanded(child: Container(width: 2, color: Couleurs.bordure)),
          ]),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titre,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: faite ? Couleurs.encre : Couleurs.texteDoux)),
                  Text(sousTitre, style: const TextStyle(fontSize: 13, color: Couleurs.texteDoux)),
                  if (commentaire != null && commentaire!.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: const Color(0xFFFFF6E8), borderRadius: BorderRadius.circular(12)),
                      child: Text('Mairie : $commentaire',
                          style: const TextStyle(fontSize: 13, color: Color(0xFF3F3A2E))),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
