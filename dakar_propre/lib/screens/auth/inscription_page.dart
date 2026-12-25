import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/validation.dart';
import '../../models/commune.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/champ_nouveau_mot_de_passe.dart';

/// Écran 2 des maquettes. Crée toujours un compte CITOYEN (le serveur l'impose).
class InscriptionPage extends StatefulWidget {
  const InscriptionPage({super.key});

  @override
  State<InscriptionPage> createState() => _InscriptionPageState();
}

class _InscriptionPageState extends State<InscriptionPage> {
  final _formKey = GlobalKey<FormState>();
  final _prenom = TextEditingController();
  final _nom = TextEditingController();
  final _telephone = TextEditingController();
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();

  List<Commune> _communes = [];
  int? _communeId;
  bool _enCours = false;
  String? _erreur;
  Map<String, String> _erreursChamps = {};

  @override
  void initState() {
    super.initState();
    _chargerCommunes();
  }

  Future<void> _chargerCommunes() async {
    try {
      final liste = await AuthService().communes();
      if (mounted) setState(() => _communes = liste);
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    }
  }

  @override
  void dispose() {
    for (final c in [_prenom, _nom, _telephone, _email, _motDePasse]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _creerCompte() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _enCours = true;
      _erreur = null;
      _erreursChamps = {};
    });
    try {
      await context.read<AuthProvider>().inscrire(
            prenom: _prenom.text.trim(),
            nom: _nom.text.trim(),
            telephone: _telephone.text.trim(),
            email: _email.text.trim(),
            communeId: _communeId,
            motDePasse: _motDePasse.text,
          );
      // Connecté : on ferme cette page, main.dart affiche déjà l'accueil citoyen.
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } on ApiException catch (e) {
      setState(() {
        _erreur = e.message;
        _erreursChamps = e.erreursChamps;
      });
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  Widget _libelle(String texte) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 14),
        child: Text(texte, style: const TextStyle(fontWeight: FontWeight.w600)),
      );

  String? _obligatoire(String? v) => (v == null || v.trim().isEmpty) ? 'Champ obligatoire' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.white, title: const Text('Créer un compte')),
      body: SafeArea(
        // Sur un grand écran (navigateur, tablette) le formulaire garde une largeur de téléphone
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                children: [
                  const Text('Rejoignez les citoyens qui gardent Dakar propre.',
                      style: TextStyle(color: Couleurs.texteDoux, fontSize: 15)),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          _libelle('Prénom'),
                          TextFormField(
                              controller: _prenom,
                              textCapitalization: TextCapitalization.words,
                              decoration: InputDecoration(errorText: _erreursChamps['prenom']),
                              validator: _obligatoire),
                        ]),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          _libelle('Nom'),
                          TextFormField(
                              controller: _nom,
                              textCapitalization: TextCapitalization.words,
                              decoration: InputDecoration(errorText: _erreursChamps['nom']),
                              validator: _obligatoire),
                        ]),
                      ),
                    ],
                  ),
                  _libelle('Téléphone'),
                  TextFormField(
                      controller: _telephone,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(errorText: _erreursChamps['telephone']),
                      validator: _obligatoire),
                  _libelle('E-mail (facultatif)'),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(errorText: _erreursChamps['email']),
                    // Facultatif, mais s'il est rempli il doit avoir la forme nom@domaine.sn
                    validator: (v) {
                      final texte = v?.trim() ?? '';
                      if (texte.isEmpty) return null;
                      return Validation.emailValide(texte) ? null : 'E-mail invalide';
                    },
                  ),
                  _libelle('Commune'),
                  DropdownButtonFormField<int>(
                    initialValue: _communeId,
                    isExpanded: true,
                    hint: Text(_communes.isEmpty ? 'Chargement des communes…' : 'Choisir votre commune'),
                    items: _communes
                        .map((c) => DropdownMenuItem<int>(value: c.id, child: Text(c.nom)))
                        .toList(),
                    onChanged: (v) => setState(() => _communeId = v),
                  ),
                  _libelle('Mot de passe'),
                  ChampNouveauMotDePasse(controller: _motDePasse, erreurServeur: _erreursChamps['motDePasse']),
                  if (_erreur != null) ...[
                    const SizedBox(height: 14),
                    Text(_erreur!, style: const TextStyle(color: Couleurs.rouge, fontWeight: FontWeight.w600)),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _enCours ? null : _creerCompte,
                    child: _enCours
                        ? const SizedBox(
                            width: 22, height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                        : const Text('Créer mon compte'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Déjà inscrit ? Se connecter', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
