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

/// A3 des maquettes : l'admin voit le signalement et change son statut.
/// Le serveur s'occupe du reste : historique, notification au citoyen, +10 points si « Nettoyé ».
/// Renvoie true à l'écran précédent si quelque chose a changé.
class TraiterSignalementPage extends StatefulWidget {
  final int id;
  const TraiterSignalementPage({super.key, required this.id});

  @override
  State<TraiterSignalementPage> createState() => _TraiterSignalementPageState();
}

class _TraiterSignalementPageState extends State<TraiterSignalementPage> {
  final _service = AdminService();
  final _commentaire = TextEditingController();
  AdminDetail? _d;
  bool _chargement = true;
  String? _erreur;
  bool _envoi = false;
  bool _modifie = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _commentaire.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = _d == null;
      _erreur = null;
    });
    try {
      final d = await _service.detail(widget.id);
      if (mounted) setState(() => _d = d);
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  /// Mêmes règles que le serveur (AdminSignalementService.transitionAutorisee).
  List<Statut> _actionsPossibles(Statut actuel) => switch (actuel) {
        Statut.signale => [Statut.enCours, Statut.nettoye, Statut.rejete],
        Statut.enCours => [Statut.nettoye, Statut.signale, Statut.rejete],
        Statut.nettoye || Statut.rejete => <Statut>[],
      };

  String _libelleAction(Statut s) => switch (s) {
        Statut.enCours => 'Prendre en charge',
        Statut.nettoye => 'Marquer nettoyé (+10 pts)',
        Statut.signale => 'Remettre en attente',
        Statut.rejete => 'Rejeter',
      };

  IconData _iconeAction(Statut s) => switch (s) {
        Statut.enCours => Icons.local_shipping_outlined,
        Statut.nettoye => Icons.check_circle_outline,
        Statut.signale => Icons.undo,
        Statut.rejete => Icons.block_outlined,
      };

  Future<void> _changer(Statut nouveau) async {
    final commentaire = _commentaire.text.trim();

    if (nouveau == Statut.rejete && commentaire.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Écris le motif du rejet : il sera envoyé au citoyen.')),
      );
      return;
    }

    // Confirmation pour les actions définitives
    if (nouveau == Statut.nettoye || nouveau == Statut.rejete) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(nouveau == Statut.nettoye ? 'Confirmer le nettoyage ?' : 'Rejeter ce signalement ?'),
          content: Text(nouveau == Statut.nettoye
              ? 'Le citoyen recevra 10 points et une notification. Cette action est définitive.'
              : 'Le citoyen recevra le motif et ne gagnera aucun point. Cette action est définitive.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
            FilledButton(
              style: nouveau == Statut.rejete ? FilledButton.styleFrom(backgroundColor: Couleurs.rouge) : null,
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Confirmer'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }

    setState(() => _envoi = true);
    try {
      final d = await _service.changerStatut(widget.id, nouveau, commentaire);
      if (!mounted) return;
      _commentaire.clear();
      setState(() {
        _d = d;
        _modifie = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Statut : ${nouveau.libelle}. Le citoyen a été notifié.')),
      );
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      // Au retour, on dit à l'écran précédent s'il doit se recharger
      onPopInvokedWithResult: (aEteFerme, _) {
        if (!aEteFerme) Navigator.of(context).pop(_modifie);
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(backgroundColor: Colors.white, title: Text(_d?.signalement.reference ?? 'Signalement')),
        body: SafeArea(
          child: LargeurMobile(
            child: EtatChargement(
              chargement: _chargement,
              erreur: _erreur,
              reessayer: _charger,
              enfant: _d == null ? const SizedBox() : _contenu(_d!),
            ),
          ),
        ),
      ),
    );
  }

  Widget _contenu(AdminDetail d) {
    final s = d.signalement;
    final c = d.citoyen;
    final point = LatLng(s.latitude, s.longitude);
    final actions = _actionsPossibles(s.statut);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        SizedBox(
          height: 200,
          child: PageView(
            children: (s.photos.isEmpty ? <String?>[null] : s.photos)
                .map((p) => Padding(padding: const EdgeInsets.only(right: 4), child: PhotoServeur(p, rayon: BorderRadius.circular(18))))
                .toList(),
          ),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: Text('${s.typeDechet.libelle} · ${Format.dateHeure(s.createdAt)}',
                style: const TextStyle(fontSize: 13, color: Couleurs.texteDoux)),
          ),
          BadgeStatut(s.statut),
        ]),
        const SizedBox(height: 4),
        Text(s.titre, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
        if (s.description != null && s.description!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(s.description!, style: const TextStyle(fontSize: 15, height: 1.4, color: Color(0xFF3F5247))),
        ],
        const SizedBox(height: 12),
        // Citoyen + position
        Row(children: [
          Expanded(child: _Info(libelle: 'Citoyen', valeur: '${c.prenom} ${c.nom}\n${c.telephone}')),
          const SizedBox(width: 8),
          Expanded(
            child: _Info(
              libelle: s.sourcePosition == 'GPS' ? 'Position GPS ±${s.precisionM ?? '?'} m' : 'Position placée à la main',
              valeur: '${s.communeNom ?? 'Commune ?'}\n${s.latitude.toStringAsFixed(5)}, ${s.longitude.toStringAsFixed(5)}',
            ),
          ),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 150,
            child: FlutterMap(
              options: MapOptions(initialCenter: point, initialZoom: 16),
              children: [fondDeCarte(), MarkerLayer(markers: [marqueurStatut(point, s.statut, taille: 26)])],
            ),
          ),
        ),
        const SizedBox(height: 18),
        // Actions
        if (actions.isEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: s.statut.fond, borderRadius: BorderRadius.circular(14)),
            child: Text(
              s.statut == Statut.nettoye
                  ? 'Dépôt nettoyé : le dossier est clos${s.pointsGagnes != null ? ' (+${s.pointsGagnes} points donnés)' : ''}.'
                  : 'Signalement rejeté : le dossier est clos.',
              style: TextStyle(color: s.statut.texte, fontWeight: FontWeight.w700),
            ),
          )
        else ...[
          const Text('Traiter le signalement', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          TextField(
            controller: _commentaire,
            maxLength: 255,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'Message au citoyen (obligatoire pour un rejet)',
            ),
          ),
          const SizedBox(height: 8),
          ...actions.map((a) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: a == Statut.rejete || a == Statut.signale
                    ? OutlinedButton.icon(
                        onPressed: _envoi ? null : () => _changer(a),
                        icon: Icon(_iconeAction(a), color: a == Statut.rejete ? Couleurs.rouge : null),
                        label: Text(_libelleAction(a),
                            style: TextStyle(color: a == Statut.rejete ? Couleurs.rouge : null, fontWeight: FontWeight.w700)),
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                      )
                    : FilledButton.icon(
                        onPressed: _envoi ? null : () => _changer(a),
                        icon: Icon(_iconeAction(a)),
                        label: Text(_libelleAction(a)),
                        style: FilledButton.styleFrom(backgroundColor: a.point),
                      ),
              )),
        ],
        const SizedBox(height: 14),
        const Text('Historique', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        ...s.historique.reversed.map((h) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Container(width: 12, height: 12, decoration: BoxDecoration(color: h.nouveau.point, shape: BoxShape.circle)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${h.ancien == null ? 'Création' : '${h.ancien!.libelle} → ${h.nouveau.libelle}'} · ${Format.dateHeure(h.date)}',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    if (h.commentaire != null && h.commentaire!.isNotEmpty)
                      Text('« ${h.commentaire} »', style: const TextStyle(color: Couleurs.texteDoux)),
                  ]),
                ),
              ]),
            )),
      ],
    );
  }
}

class _Info extends StatelessWidget {
  final String libelle;
  final String valeur;
  const _Info({required this.libelle, required this.valeur});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Couleurs.fond, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(libelle, style: const TextStyle(fontSize: 12, color: Couleurs.texteDoux)),
        const SizedBox(height: 2),
        Text(valeur, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}
