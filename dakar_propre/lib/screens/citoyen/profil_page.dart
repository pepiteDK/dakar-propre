import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../models/profil.dart';
import '../../providers/auth_provider.dart';
import '../../services/signalement_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/communs.dart';
import 'modifier_profil_page.dart';

/// Écran 8 des maquettes : points, niveau, classement de la commune, déconnexion.
class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  final _service = SignalementService();
  bool _chargement = true;
  String? _erreur;
  Profil? _profil;
  Classement? _classement;
  String? _messageClassement;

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
      final profil = await _service.profil();
      Classement? classement;
      String? message;
      try {
        classement = await _service.classement();
      } on ApiException catch (e) {
        message = e.message; // ex. « Choisis ta commune… » : le profil s'affiche quand même
      }
      if (!mounted) return;
      context.read<AuthProvider>().majUtilisateur(profil.utilisateur);
      setState(() {
        _profil = profil;
        _classement = classement;
        _messageClassement = message;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  /// Ouvre un écran de modification ; s'il renvoie true, on recharge le profil.
  Future<void> _ouvrir(Widget page) async {
    final modifie = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => page));
    if (modifie == true) _charger();
  }

  Future<void> _deconnecter() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Se déconnecter ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Se déconnecter')),
        ],
      ),
    );
    if (ok == true && mounted) context.read<AuthProvider>().deconnecter();
  }

  @override
  Widget build(BuildContext context) {
    return EtatChargement(
      chargement: _chargement,
      erreur: _erreur,
      reessayer: _charger,
      enfant: _profil == null ? const SizedBox() : RefreshIndicator(onRefresh: _charger, child: _contenu(_profil!)),
    );
  }

  Widget _contenu(Profil p) {
    final u = p.utilisateur;
    return ListView(
      padding: const EdgeInsets.only(bottom: 100),
      children: [
        // En-tête vert foncé
        Container(
          color: Couleurs.vertFonce,
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 60),
          child: Row(children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: Couleurs.orange,
              child: Text(u.initiales,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Couleurs.vertFonce)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${u.prenom} ${u.nom}',
                    style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
                Text('${u.communeNom ?? 'Commune non choisie'} · ${u.telephone}',
                    style: const TextStyle(color: Color(0xFFCFE3D8))),
              ]),
            ),
          ]),
        ),
        // Carte des points, qui chevauche l'en-tête
        Transform.translate(
          offset: const Offset(0, -40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Carte(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Mes points', style: TextStyle(color: Couleurs.texteDoux)),
                        Text('${u.points}',
                            style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: Color(0xFF7A4300))),
                      ]),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: const Color(0xFFFFF1DC), borderRadius: BorderRadius.circular(12)),
                      child: Text('Niveau ${p.niveau}',
                          style: const TextStyle(color: Color(0xFF7A4300), fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: p.progression,
                    minHeight: 10,
                    backgroundColor: const Color(0xFFEEF1EC),
                    color: Couleurs.orange,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  p.prochainNiveau == null
                      ? 'Niveau maximum atteint. Bravo !'
                      : 'Encore ${p.pointsPourProchainNiveau} points pour devenir ${p.prochainNiveau}',
                  style: const TextStyle(fontSize: 13, color: Couleurs.texteDoux),
                ),
                if (p.rangCommune != null) ...[
                  const SizedBox(height: 4),
                  Text('${p.rangCommune}${p.rangCommune == 1 ? 'er' : 'e'} de ta commune',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                ],
              ]),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(_classement == null ? 'Classement' : 'Classement · ${_classement!.communeNom}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            if (_classement == null)
              Carte(child: Text(_messageClassement ?? 'Classement indisponible.', style: const TextStyle(color: Couleurs.texteDoux)))
            else
              Carte(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: Column(children: [
                  for (final e in _classement!.top) _LigneClassement(e),
                  // Si je ne suis pas dans le top 10, on ajoute ma ligne à la fin
                  if (!_classement!.top.any((e) => e.moi)) _LigneClassement(_classement!.moi),
                ]),
              ),
            const SizedBox(height: 20),
            Carte(
              padding: EdgeInsets.zero,
              child: Column(children: [
                ListTile(
                  leading: const Icon(Icons.edit_outlined, color: Couleurs.vert),
                  title: const Text('Modifier mon profil', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Nom, e-mail, commune'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _ouvrir(const ModifierProfilPage()),
                ),
                const Divider(height: 1, color: Color(0xFFEEF1EC)),
                ListTile(
                  leading: const Icon(Icons.lock_outline, color: Couleurs.vert),
                  title: const Text('Changer mon mot de passe', style: TextStyle(fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _ouvrir(const ChangerMotDePassePage()),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _deconnecter,
              icon: const Icon(Icons.logout, color: Couleurs.rouge),
              label: const Text('Se déconnecter', style: TextStyle(color: Couleurs.rouge, fontWeight: FontWeight.w700)),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            ),
          ]),
        ),
      ],
    );
  }
}

class _LigneClassement extends StatelessWidget {
  final EntreeClassement e;
  const _LigneClassement(this.e);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFEEF1EC)))),
      child: Row(children: [
        SizedBox(
          width: 30,
          child: Text('${e.rang}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Couleurs.texteDoux)),
        ),
        Expanded(
          child: Text(e.moi ? '${e.nom} (moi)' : e.nom,
              style: TextStyle(fontSize: 15, fontWeight: e.moi ? FontWeight.w800 : FontWeight.w500)),
        ),
        Text('${e.points} pts', style: const TextStyle(fontWeight: FontWeight.w700)),
      ]),
    );
  }
}
