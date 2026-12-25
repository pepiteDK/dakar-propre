import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../config/api_config.dart';
import '../models/signalement.dart';
import '../theme/app_theme.dart';

/// Centre de Dakar, pour les cartes quand on n'a pas encore de position.
const LatLng centreDakar = LatLng(14.6928, -17.4467);

/// Pastille de statut : « Signalé » orange, « En cours » bleu, « Nettoyé » vert.
class BadgeStatut extends StatelessWidget {
  final Statut statut;
  const BadgeStatut(this.statut, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: statut.fond, borderRadius: BorderRadius.circular(10)),
      child: Text(statut.libelle,
          style: TextStyle(color: statut.texte, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}

/// Photo venant du serveur, avec un fond et une icône pendant le chargement ou en cas d'erreur.
class PhotoServeur extends StatelessWidget {
  final String? chemin;
  final double? largeur;
  final double? hauteur;
  final BorderRadius rayon;

  const PhotoServeur(this.chemin,
      {super.key, this.largeur, this.hauteur, this.rayon = const BorderRadius.all(Radius.circular(12))});

  @override
  Widget build(BuildContext context) {
    final vide = Container(
      width: largeur,
      height: hauteur,
      color: const Color(0xFFE9E2D6),
      alignment: Alignment.center,
      child: const Icon(Icons.delete_outline, color: Color(0xFF7A6A55)),
    );
    if (chemin == null) return ClipRRect(borderRadius: rayon, child: vide);
    return ClipRRect(
      borderRadius: rayon,
      child: Image.network(
        ApiConfig.urlComplete(chemin!),
        width: largeur,
        height: hauteur,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => vide,
        loadingBuilder: (_, enfant, progression) => progression == null ? enfant : vide,
      ),
    );
  }
}

/// Fond de carte OpenStreetMap (gratuit, sans clé API).
TileLayer fondDeCarte() => TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'sn.dakarpropre.dakar_propre',
    );

/// Point coloré selon le statut, pour les cartes.
Marker marqueurStatut(LatLng point, Statut statut, {double taille = 22}) => Marker(
      point: point,
      width: taille,
      height: taille,
      child: Container(
        decoration: BoxDecoration(
          color: statut.point,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 4)],
        ),
      ),
    );

/// Écran de chargement / d'erreur réutilisable.
class EtatChargement extends StatelessWidget {
  final bool chargement;
  final String? erreur;
  final VoidCallback? reessayer;
  final Widget enfant;

  const EtatChargement({super.key, required this.chargement, this.erreur, this.reessayer, required this.enfant});

  @override
  Widget build(BuildContext context) {
    if (chargement) return const Center(child: CircularProgressIndicator());
    if (erreur != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 48, color: Couleurs.texteDoux),
              const SizedBox(height: 12),
              Text(erreur!, textAlign: TextAlign.center, style: const TextStyle(color: Couleurs.texteDoux)),
              if (reessayer != null) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(onPressed: reessayer, icon: const Icon(Icons.refresh), label: const Text('Réessayer')),
              ],
            ],
          ),
        ),
      );
    }
    return enfant;
  }
}

/// Carte blanche arrondie utilisée sur tous les écrans.
class Carte extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  const Carte({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Une ligne de liste de signalement (Accueil, Mes signalements).
class LigneSignalement extends StatelessWidget {
  final SignalementResume s;
  final VoidCallback onTap;
  const LigneSignalement(this.s, {super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Carte(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          PhotoServeur(s.photoUrl, largeur: 58, hauteur: 58),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.titre, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 3),
                Text('${s.reference} · ${s.communeNom ?? 'Commune non précisée'}',
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: Couleurs.texteDoux)),
                const SizedBox(height: 6),
                BadgeStatut(s.statut),
              ],
            ),
          ),
          if (s.pointsGagnes != null)
            Text('+${s.pointsGagnes} pts',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF7A4300))),
        ],
      ),
    );
  }
}

/// Garde une largeur de téléphone sur les grands écrans (navigateur, tablette).
class LargeurMobile extends StatelessWidget {
  final Widget child;
  const LargeurMobile({super.key, required this.child});

  @override
  Widget build(BuildContext context) =>
      Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: child));
}
