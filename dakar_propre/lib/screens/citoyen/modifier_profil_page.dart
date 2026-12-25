import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/validation.dart';
import '../../models/commune.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/champ_nouveau_mot_de_passe.dart';
import '../../widgets/communs.dart';

/// Modifier prénom, nom, e-mail et commune.
/// Le téléphone n'est pas modifiable : c'est l'identifiant de connexion.
class ModifierProfilPage extends StatefulWidget {
  const ModifierProfilPage({super.key});

  @override
  State<ModifierProfilPage> createState() => _ModifierProfilPageState();
}

class _ModifierProfilPageState extends State<ModifierProfilPage> {
  final _formKey = GlobalKey<FormState>();
  final _service = AuthService();
  late final TextEditingController _prenom;
  late final TextEditingController _nom;
  late final TextEditingController _email;
  late final String _telephone;
  int? _communeId;
  List<Commune> _communes = [];
  bool _envoi = false;
  String? _erreur;
  Map<String, String> _erreursChamps = {};

  @override
  void initState() {
    super.initState();
    final u = context.read<AuthProvider>().utilisateur!;
    _prenom = TextEditingController(text: u.prenom);
    _nom = TextEditingController(text: u.nom);
    _email = TextEditingController(text: u.email ?? '');
    _telephone = u.telephone;
    _communeId = u.communeId;
    _chargerCommunes();
  }

  Future<void> _chargerCommunes() async {
    try {
      final c = await _service.communes();
      if (mounted) setState(() => _communes = c);
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    }
  }

  @override
  void dispose() {
    _prenom.dispose();
    _nom.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _envoi = true;
      _erreur = null;
      _erreursChamps = {};
    });
    try {
      final u = await _service.modifierProfil(
        prenom: _prenom.text.trim(),
        nom: _nom.text.trim(),
        email: _email.text.trim(),
        communeId: _communeId,
      );
      if (!mounted) return;
      context.read<AuthProvider>().majUtilisateur(u);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profil mis à jour.')));
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _erreur = e.message;
          _erreursChamps = e.erreursChamps;
        });
      }
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  String? _obligatoire(String? v) => (v == null || v.trim().isEmpty) ? 'Champ obligatoire' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.white, title: const Text('Modifier mon profil')),
      body: SafeArea(
        child: LargeurMobile(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                TextFormField(
                  controller: _prenom,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(labelText: 'Prénom', errorText: _erreursChamps['prenom']),
                  validator: _obligatoire,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nom,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(labelText: 'Nom', errorText: _erreursChamps['nom']),
                  validator: _obligatoire,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: _telephone,
                  enabled: false,
                  decoration: const InputDecoration(
                    labelText: 'Téléphone',
                    helperText: 'Non modifiable : il sert à te connecter.',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(labelText: 'E-mail (facultatif)', errorText: _erreursChamps['email']),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty || Validation.emailValide(v)) ? null : 'E-mail invalide',
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  // La clé force la reconstruction une fois les communes chargées (présélection)
                  key: ValueKey(_communes.length),
                  initialValue: _communes.any((c) => c.id == _communeId) ? _communeId : null,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Commune'),
                  hint: Text(_communes.isEmpty ? 'Chargement des communes…' : 'Choisir ta commune'),
                  items: _communes.map((c) => DropdownMenuItem<int>(value: c.id, child: Text(c.nom))).toList(),
                  onChanged: (v) => setState(() => _communeId = v),
                ),
                const SizedBox(height: 6),
                const Text('Ta commune sert au classement des citoyens.',
                    style: TextStyle(fontSize: 12.5, color: Couleurs.texteDoux)),
                if (_erreur != null) ...[
                  const SizedBox(height: 14),
                  Text(_erreur!, style: const TextStyle(color: Couleurs.rouge, fontWeight: FontWeight.w600)),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _envoi ? null : _enregistrer,
                  child: Text(_envoi ? 'Enregistrement…' : 'Enregistrer'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Changer son mot de passe : l'ancien est demandé, le nouveau suit les mêmes règles qu'à l'inscription.
class ChangerMotDePassePage extends StatefulWidget {
  const ChangerMotDePassePage({super.key});

  @override
  State<ChangerMotDePassePage> createState() => _ChangerMotDePassePageState();
}

class _ChangerMotDePassePageState extends State<ChangerMotDePassePage> {
  final _ancien = TextEditingController();
  final _nouveau = TextEditingController();
  final _confirmation = TextEditingController();
  bool _ancienVisible = false;
  bool _envoi = false;
  String? _erreur;
  Map<String, String> _erreursChamps = {};

  @override
  void dispose() {
    _ancien.dispose();
    _nouveau.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    setState(() {
      _erreur = null;
      _erreursChamps = {};
    });
    if (_ancien.text.isEmpty) {
      setState(() => _erreur = 'Indique ton mot de passe actuel.');
      return;
    }
    if (!Validation.motDePasseValide(_nouveau.text)) {
      setState(() => _erreur = 'Le nouveau mot de passe ne respecte pas les règles.');
      return;
    }
    if (_nouveau.text != _confirmation.text) {
      setState(() => _erreur = 'Les deux nouveaux mots de passe ne sont pas identiques.');
      return;
    }

    setState(() => _envoi = true);
    try {
      await AuthService().changerMotDePasse(_ancien.text, _nouveau.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mot de passe modifié.')));
      Navigator.of(context).pop(false); // rien à recharger dans le profil
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _erreur = e.message;
          _erreursChamps = e.erreursChamps;
        });
      }
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final confirmationOk = _confirmation.text.isNotEmpty && _confirmation.text == _nouveau.text;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.white, title: const Text('Changer mon mot de passe')),
      body: SafeArea(
        child: LargeurMobile(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextField(
                controller: _ancien,
                obscureText: !_ancienVisible,
                decoration: InputDecoration(
                  labelText: 'Mot de passe actuel',
                  errorText: _erreursChamps['ancienMotDePasse'],
                  suffixIcon: IconButton(
                    tooltip: _ancienVisible ? 'Masquer' : 'Afficher',
                    icon: Icon(_ancienVisible ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _ancienVisible = !_ancienVisible),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text('Nouveau mot de passe', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              ChampNouveauMotDePasse(controller: _nouveau, erreurServeur: _erreursChamps['nouveauMotDePasse']),
              const SizedBox(height: 12),
              TextField(
                controller: _confirmation,
                obscureText: true,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Confirmer le nouveau mot de passe',
                  suffixIcon: _confirmation.text.isEmpty
                      ? null
                      : Icon(confirmationOk ? Icons.check_circle : Icons.cancel,
                          color: confirmationOk ? Couleurs.vert : Couleurs.rouge),
                ),
              ),
              if (_erreur != null) ...[
                const SizedBox(height: 14),
                Text(_erreur!, style: const TextStyle(color: Couleurs.rouge, fontWeight: FontWeight.w600)),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _envoi ? null : _valider,
                child: Text(_envoi ? 'Modification…' : 'Changer le mot de passe'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
