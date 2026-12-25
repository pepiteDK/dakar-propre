import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/validation.dart';
import '../../models/admin.dart';
import '../../services/admin_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/champ_nouveau_mot_de_passe.dart';
import '../../widgets/communs.dart';

/// Gestion des comptes : liste des citoyens (points, signalements), désactivation,
/// et création d'un autre administrateur (seul moyen d'en créer un).
class AdminCitoyensPage extends StatefulWidget {
  const AdminCitoyensPage({super.key});

  @override
  State<AdminCitoyensPage> createState() => _AdminCitoyensPageState();
}

class _AdminCitoyensPageState extends State<AdminCitoyensPage> {
  final _service = AdminService();
  final _recherche = TextEditingController();
  Timer? _attente;
  List<AdminCitoyen> _liste = [];
  int _total = 0;
  bool _chargement = true;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _attente?.cancel();
    _recherche.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = _liste.isEmpty;
      _erreur = null;
    });
    try {
      final r = await _service.citoyens(recherche: _recherche.text);
      if (mounted) {
        setState(() {
          _liste = r.contenu;
          _total = r.totalElements;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _basculer(AdminCitoyen c) async {
    final desactiver = c.actif;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(desactiver ? 'Désactiver ${c.prenom} ${c.nom} ?' : 'Réactiver ${c.prenom} ${c.nom} ?'),
        content: Text(desactiver
            ? "La personne ne pourra plus se connecter ni signaler. Ses signalements restent visibles."
            : 'La personne pourra de nouveau se connecter.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Annuler')),
          FilledButton(
            style: desactiver ? FilledButton.styleFrom(backgroundColor: Couleurs.rouge) : null,
            onPressed: () => Navigator.pop(d, true),
            child: Text(desactiver ? 'Désactiver' : 'Réactiver'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _service.activerCompte(c.id, !c.actif);
      await _charger();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _recherche,
                onChanged: (_) {
                  _attente?.cancel();
                  _attente = Timer(const Duration(milliseconds: 400), _charger);
                },
                decoration: const InputDecoration(
                  hintText: 'Nom ou téléphone',
                  prefixIcon: Icon(Icons.search),
                  fillColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'Créer un administrateur',
              style: IconButton.styleFrom(backgroundColor: Couleurs.encre, minimumSize: const Size(52, 52)),
              icon: const Icon(Icons.person_add_alt_1_outlined),
              onPressed: () async {
                final cree = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const CreerAdminPage()),
                );
                if (cree == true && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Compte administrateur créé.')),
                  );
                }
              },
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 6),
          child: Text('$_total citoyen${_total > 1 ? 's' : ''} · triés par points',
              style: const TextStyle(fontSize: 12.5, color: Couleurs.texteDoux)),
        ),
        Expanded(
          child: EtatChargement(
            chargement: _chargement,
            erreur: _erreur,
            reessayer: _charger,
            enfant: RefreshIndicator(
              onRefresh: _charger,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                itemCount: _liste.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final c = _liste[i];
                  return Carte(
                    padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                    child: Row(children: [
                      CircleAvatar(
                        backgroundColor: c.actif ? Couleurs.nettoyeFond : Couleurs.rejeteFond,
                        child: Text('${c.prenom[0]}${c.nom[0]}'.toUpperCase(),
                            style: TextStyle(color: c.actif ? Couleurs.nettoyeTexte : Couleurs.rejeteTexte, fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${c.prenom} ${c.nom}${c.actif ? '' : ' · désactivé'}',
                              style: TextStyle(fontWeight: FontWeight.w700, color: c.actif ? Couleurs.encre : Couleurs.texteDoux)),
                          Text('${c.telephone} · ${c.communeNom ?? 'commune ?'}',
                              style: const TextStyle(fontSize: 12.5, color: Couleurs.texteDoux)),
                          Text('${c.points} pts · ${c.nombreSignalements} signalement${c.nombreSignalements > 1 ? 's' : ''}',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                        ]),
                      ),
                      Switch(
                        value: c.actif,
                        onChanged: (_) => _basculer(c),
                        activeThumbColor: Couleurs.vert,
                      ),
                    ]),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Création d'un autre compte administrateur (impossible depuis l'inscription publique).
class CreerAdminPage extends StatefulWidget {
  const CreerAdminPage({super.key});

  @override
  State<CreerAdminPage> createState() => _CreerAdminPageState();
}

class _CreerAdminPageState extends State<CreerAdminPage> {
  final _formKey = GlobalKey<FormState>();
  final _prenom = TextEditingController();
  final _nom = TextEditingController();
  final _telephone = TextEditingController();
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();
  bool _envoi = false;
  String? _erreur;
  Map<String, String> _erreursChamps = {};

  @override
  void dispose() {
    for (final c in [_prenom, _nom, _telephone, _email, _motDePasse]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _creer() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _envoi = true;
      _erreur = null;
      _erreursChamps = {};
    });
    try {
      await AdminService().creerAdmin(
        prenom: _prenom.text.trim(),
        nom: _nom.text.trim(),
        telephone: _telephone.text.trim(),
        email: _email.text.trim(),
        motDePasse: _motDePasse.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() {
        _erreur = e.message;
        _erreursChamps = e.erreursChamps;
      });
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  String? _obligatoire(String? v) => (v == null || v.trim().isEmpty) ? 'Champ obligatoire' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.white, title: const Text('Nouvel administrateur')),
      body: SafeArea(
        child: LargeurMobile(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text("Ce compte aura accès à tout l'espace administrateur.",
                    style: TextStyle(color: Couleurs.texteDoux)),
                const SizedBox(height: 16),
                TextFormField(controller: _prenom, decoration: InputDecoration(labelText: 'Prénom', errorText: _erreursChamps['prenom']), validator: _obligatoire),
                const SizedBox(height: 12),
                TextFormField(controller: _nom, decoration: InputDecoration(labelText: 'Nom', errorText: _erreursChamps['nom']), validator: _obligatoire),
                const SizedBox(height: 12),
                TextFormField(controller: _telephone, keyboardType: TextInputType.phone,
                    decoration: InputDecoration(labelText: 'Téléphone', errorText: _erreursChamps['telephone']), validator: _obligatoire),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(labelText: 'E-mail (facultatif)', errorText: _erreursChamps['email']),
                  validator: (v) => (v == null || v.trim().isEmpty || Validation.emailValide(v)) ? null : 'E-mail invalide',
                ),
                const SizedBox(height: 16),
                const Text('Mot de passe', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                ChampNouveauMotDePasse(controller: _motDePasse, erreurServeur: _erreursChamps['motDePasse']),
                if (_erreur != null) ...[
                  const SizedBox(height: 12),
                  Text(_erreur!, style: const TextStyle(color: Couleurs.rouge, fontWeight: FontWeight.w600)),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _envoi ? null : _creer,
                  child: Text(_envoi ? 'Création…' : 'Créer le compte administrateur'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
