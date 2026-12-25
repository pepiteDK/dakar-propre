import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../models/profil.dart';
import '../../services/signalement_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/communs.dart';
import 'detail_signalement_page.dart';

/// Écran 7 des maquettes : les alertes (statut changé, points gagnés…).
class NotificationsPage extends StatefulWidget {
  final VoidCallback surChangement; // pour mettre à jour la pastille rouge de la barre du bas
  const NotificationsPage({super.key, required this.surChangement});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _service = SignalementService();
  bool _chargement = true;
  String? _erreur;
  int _nonLues = 0;
  List<AppNotification> _liste = [];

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
      final (nonLues, liste) = await _service.notifications();
      if (mounted) {
        setState(() {
          _nonLues = nonLues;
          _liste = liste;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _toutLire() async {
    try {
      await _service.toutLire();
      await _charger();
      widget.surChangement();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _ouvrir(AppNotification n) async {
    if (!n.lu) {
      try {
        await _service.marquerLue(n.id);
        widget.surChangement();
      } catch (_) {/* pas bloquant */}
    }
    if (n.signalementId != null && mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DetailSignalementPage(id: n.signalementId!)),
      );
    }
    _charger();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
          child: Row(children: [
            const Expanded(child: Text('Alertes', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800))),
            if (_nonLues > 0) TextButton(onPressed: _toutLire, child: const Text('Tout marquer lu')),
          ]),
        ),
        Expanded(
          child: EtatChargement(
            chargement: _chargement,
            erreur: _erreur,
            reessayer: _charger,
            enfant: RefreshIndicator(
              onRefresh: _charger,
              child: _liste.isEmpty
                  ? ListView(children: const [
                      SizedBox(height: 80),
                      Center(child: Text('Aucune alerte pour le moment.', style: TextStyle(color: Couleurs.texteDoux))),
                    ])
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                      itemCount: _liste.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => _LigneNotification(_liste[i], onTap: () => _ouvrir(_liste[i])),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LigneNotification extends StatelessWidget {
  final AppNotification n;
  final VoidCallback onTap;
  const _LigneNotification(this.n, {required this.onTap});

  /// Couleur selon le sujet du titre (même code couleur que les statuts).
  (Color, Color, IconData) get _style {
    final t = n.titre.toLowerCase();
    if (t.contains('rejet')) return (Couleurs.rejeteFond, Couleurs.rejetePoint, Icons.block_outlined);
    if (t.contains('nettoy') || t.contains('point')) return (Couleurs.nettoyeFond, Couleurs.nettoyePoint, Icons.check_circle_outline);
    if (t.contains('charge')) return (Couleurs.enCoursFond, Couleurs.enCoursPoint, Icons.local_shipping_outlined);
    return (Couleurs.signaleFond, Couleurs.signalePoint, Icons.mark_email_read_outlined);
  }

  @override
  Widget build(BuildContext context) {
    final (fond, couleur, icone) = _style;
    return Carte(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(14)),
            child: Icon(icone, color: couleur),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(n.titre, style: TextStyle(fontSize: 15, fontWeight: n.lu ? FontWeight.w600 : FontWeight.w800)),
                const SizedBox(height: 3),
                Text(n.message, style: const TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF3F5247))),
                const SizedBox(height: 4),
                Text(Format.ilYa(n.createdAt), style: const TextStyle(fontSize: 12, color: Couleurs.texteDoux)),
              ],
            ),
          ),
          if (!n.lu)
            Container(
              margin: const EdgeInsets.only(top: 6),
              width: 9,
              height: 9,
              decoration: const BoxDecoration(color: Couleurs.signalePoint, shape: BoxShape.circle),
            ),
        ],
      ),
    );
  }
}
