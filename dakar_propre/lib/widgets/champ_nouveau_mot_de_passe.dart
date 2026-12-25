import 'package:flutter/material.dart';

import '../core/validation.dart';
import '../theme/app_theme.dart';

/// Champ « nouveau mot de passe » réutilisable (inscription, mot de passe oublié) :
/// bordure rouge tant que les règles ne sont pas remplies, verte ensuite,
/// et la liste des 3 règles cochées en direct.
class ChampNouveauMotDePasse extends StatefulWidget {
  final TextEditingController controller;
  final String? erreurServeur;
  final String indication;

  const ChampNouveauMotDePasse({
    super.key,
    required this.controller,
    this.erreurServeur,
    this.indication = '',
  });

  @override
  State<ChampNouveauMotDePasse> createState() => _ChampNouveauMotDePasseState();
}

class _ChampNouveauMotDePasseState extends State<ChampNouveauMotDePasse> {
  bool _masquer = true;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_redessiner);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_redessiner);
    super.dispose();
  }

  void _redessiner() => setState(() {});

  OutlineInputBorder _bordure(Color couleur, double epaisseur) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: couleur, width: epaisseur),
      );

  @override
  Widget build(BuildContext context) {
    final mdp = widget.controller.text;
    final valide = Validation.motDePasseValide(mdp);
    // Vide : neutre. Dès la première lettre : rouge, puis vert quand tout est bon
    final couleur = mdp.isEmpty ? Couleurs.bordure : (valide ? Couleurs.vert : Couleurs.rouge);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: widget.controller,
          obscureText: _masquer,
          decoration: InputDecoration(
            hintText: widget.indication.isEmpty ? null : widget.indication,
            errorText: widget.erreurServeur,
            enabledBorder: _bordure(couleur, mdp.isEmpty ? 1.5 : 2),
            focusedBorder: _bordure(mdp.isEmpty ? Couleurs.vert : couleur, 2),
            suffixIcon: IconButton(
              tooltip: _masquer ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
              icon: Icon(_masquer ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              onPressed: () => setState(() => _masquer = !_masquer),
            ),
          ),
          validator: (v) => Validation.motDePasseValide(v ?? '')
              ? null
              : 'Le mot de passe ne respecte pas les règles ci-dessous',
        ),
        const SizedBox(height: 10),
        _Regle(texte: '8 caractères minimum', ok: Validation.assezLong(mdp), actif: mdp.isNotEmpty),
        _Regle(texte: 'Au moins une lettre majuscule', ok: Validation.aUneMajuscule(mdp), actif: mdp.isNotEmpty),
        _Regle(texte: 'Au moins un chiffre', ok: Validation.aUnChiffre(mdp), actif: mdp.isNotEmpty),
      ],
    );
  }
}

/// Une règle : grise au départ, puis rouge ✗ ou verte ✓.
class _Regle extends StatelessWidget {
  final String texte;
  final bool ok;
  final bool actif;
  const _Regle({required this.texte, required this.ok, required this.actif});

  @override
  Widget build(BuildContext context) {
    final couleur = !actif ? Couleurs.texteDoux : (ok ? Couleurs.vert : Couleurs.rouge);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(ok ? Icons.check_circle : Icons.cancel_outlined, size: 18, color: couleur),
          const SizedBox(width: 8),
          Text(texte,
              style: TextStyle(color: couleur, fontSize: 13.5, fontWeight: ok ? FontWeight.w600 : FontWeight.w400)),
        ],
      ),
    );
  }
}
