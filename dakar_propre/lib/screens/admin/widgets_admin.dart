import 'package:flutter/material.dart';

import '../../models/admin.dart';
import '../../theme/app_theme.dart';
import '../../widgets/communs.dart';

/// Une ligne de signalement côté admin : photo, titre, citoyen, ancienneté, statut.
class LigneAdminSignalement extends StatelessWidget {
  final AdminSignalement s;
  final VoidCallback onTap;
  const LigneAdminSignalement(this.s, {super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final anciennete = switch (s.joursDepuisSignalement) {
      0 => "aujourd'hui",
      1 => 'hier',
      final j => 'il y a $j jours',
    };
    return Carte(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          PhotoServeur(s.photoUrl, largeur: 56, hauteur: 56),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(s.titre, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 6),
                  BadgeStatut(s.statut),
                ]),
                const SizedBox(height: 4),
                Text('${s.reference} · ${s.communeNom ?? 'Commune ?'} · $anciennete',
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, color: Couleurs.texteDoux)),
                Text('par ${s.citoyenNom}',
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, color: Couleurs.texteDoux)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
