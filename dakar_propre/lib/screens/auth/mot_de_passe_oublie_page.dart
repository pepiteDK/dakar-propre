import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/champ_nouveau_mot_de_passe.dart';

/// « Mot de passe oublié » en 3 étapes sur le même écran :
///   1. numéro de téléphone → un code est envoyé par SMS
///   2. code à 6 chiffres   → le serveur renvoie un jeton à usage unique
///   3. nouveau mot de passe (règles rouge/vert)
/// À la fin, la page se ferme et renvoie le numéro pour pré-remplir la connexion.
class MotDePasseOubliePage extends StatefulWidget {
  final String telephoneInitial;
  const MotDePasseOubliePage({super.key, this.telephoneInitial = ''});

  @override
  State<MotDePasseOubliePage> createState() => _MotDePasseOubliePageState();
}

class _MotDePasseOubliePageState extends State<MotDePasseOubliePage> {
  final _service = AuthService();
  final _formKey = GlobalKey<FormState>();
  late final _telephone = TextEditingController(text: widget.telephoneInitial);
  final _code = TextEditingController();
  final _motDePasse = TextEditingController();

  int _etape = 0; // 0 = téléphone, 1 = code, 2 = nouveau mot de passe
  String? _jeton;
  bool _enCours = false;
  String? _erreur;
  String? _info;
  Map<String, String> _erreursChamps = {};

  // Bouton « Renvoyer le code » bloqué 60 secondes
  Timer? _minuteur;
  int _secondesAvantRenvoi = 0;

  @override
  void dispose() {
    _minuteur?.cancel();
    _telephone.dispose();
    _code.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  void _lancerMinuteur() {
    _minuteur?.cancel();
    setState(() => _secondesAvantRenvoi = 60);
    _minuteur = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _secondesAvantRenvoi--);
      if (_secondesAvantRenvoi <= 0) t.cancel();
    });
  }

  /// Exécute une action réseau avec l'indicateur de chargement et l'affichage des erreurs.
  Future<void> _executer(Future<void> Function() action) async {
    setState(() {
      _enCours = true;
      _erreur = null;
      _erreursChamps = {};
    });
    try {
      await action();
    } on ApiException catch (e) {
      setState(() {
        _erreur = e.message;
        _erreursChamps = e.erreursChamps;
      });
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  Future<void> _envoyerCode() async {
    if (_etape == 0 && !_formKey.currentState!.validate()) return;
    await _executer(() async {
      final message = await _service.demanderCode(_telephone.text.trim());
      setState(() {
        _info = message;
        _etape = 1;
        _code.clear();
      });
      _lancerMinuteur();
    });
  }

  Future<void> _verifierCode() async {
    if (!_formKey.currentState!.validate()) return;
    await _executer(() async {
      final jeton = await _service.verifierCode(_telephone.text.trim(), _code.text.trim());
      setState(() {
        _jeton = jeton;
        _etape = 2;
        _info = null;
      });
    });
  }

  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate()) return;
    await _executer(() async {
      final message = await _service.reinitialiser(_jeton!, _motDePasse.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      Navigator.of(context).pop(_telephone.text.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final titres = ['Mot de passe oublié', 'Code de vérification', 'Nouveau mot de passe'];
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.white, title: Text(titres[_etape])),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                children: [
                  _Progression(etape: _etape),
                  const SizedBox(height: 24),
                  ..._contenuEtape(),
                  if (_info != null) ...[
                    const SizedBox(height: 14),
                    _Bandeau(texte: _info!, fond: Couleurs.nettoyeFond, couleur: Couleurs.nettoyeTexte,
                        icone: Icons.sms_outlined),
                  ],
                  if (_erreur != null) ...[
                    const SizedBox(height: 14),
                    _Bandeau(texte: _erreur!, fond: const Color(0xFFFDECEA), couleur: Couleurs.rouge,
                        icone: Icons.error_outline),
                  ],
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: _enCours ? null : [_envoyerCode, _verifierCode, _enregistrer][_etape],
                    child: _enCours
                        ? const SizedBox(width: 22, height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                        : Text(['Recevoir un code', 'Vérifier le code', 'Enregistrer le mot de passe'][_etape]),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _contenuEtape() {
    switch (_etape) {
      case 0:
        return [
          const Text('Entre le numéro de ton compte. Tu recevras un code à 6 chiffres par SMS.',
              style: TextStyle(color: Couleurs.texteDoux, fontSize: 15, height: 1.4)),
          const SizedBox(height: 18),
          const Text('Téléphone', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextFormField(
            controller: _telephone,
            keyboardType: TextInputType.phone,
            autofocus: true,
            decoration: InputDecoration(errorText: _erreursChamps['telephone']),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Entre ton numéro' : null,
          ),
        ];
      case 1:
        return [
          Text('Saisis le code reçu par SMS au ${_telephone.text.trim()}. Il est valable 10 minutes.',
              style: const TextStyle(color: Couleurs.texteDoux, fontSize: 15, height: 1.4)),
          const SizedBox(height: 18),
          TextFormField(
            controller: _code,
            keyboardType: TextInputType.number,
            autofocus: true,
            maxLength: 6,
            textAlign: TextAlign.center,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(fontSize: 28, letterSpacing: 12, fontWeight: FontWeight.w700),
            decoration: InputDecoration(counterText: '', errorText: _erreursChamps['code']),
            validator: (v) => (v == null || v.length != 6) ? 'Le code contient 6 chiffres' : null,
            onChanged: (v) {
              if (v.length == 6 && !_enCours) _verifierCode(); // vérifie dès le 6e chiffre
            },
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: _enCours ? null : () => setState(() {
                  _etape = 0;
                  _info = null;
                  _erreur = null;
                }),
                child: const Text('Changer de numéro'),
              ),
              TextButton(
                onPressed: (_enCours || _secondesAvantRenvoi > 0) ? null : _envoyerCode,
                child: Text(_secondesAvantRenvoi > 0
                    ? 'Renvoyer (${_secondesAvantRenvoi}s)'
                    : 'Renvoyer le code'),
              ),
            ],
          ),
        ];
      default:
        return [
          const Text('Choisis un nouveau mot de passe.',
              style: TextStyle(color: Couleurs.texteDoux, fontSize: 15)),
          const SizedBox(height: 18),
          const Text('Nouveau mot de passe', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          ChampNouveauMotDePasse(controller: _motDePasse, erreurServeur: _erreursChamps['motDePasse']),
        ];
    }
  }
}

/// Les 3 étapes en haut de l'écran : 1 Numéro · 2 Code · 3 Mot de passe
class _Progression extends StatelessWidget {
  final int etape;
  const _Progression({required this.etape});

  @override
  Widget build(BuildContext context) {
    const libelles = ['Numéro', 'Code', 'Mot de passe'];
    return Row(
      children: List.generate(3, (i) {
        final fait = i < etape;
        final actuel = i == etape;
        final couleur = (fait || actuel) ? Couleurs.vert : Couleurs.bordure;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i < 2 ? 8 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 5, decoration: BoxDecoration(color: couleur, borderRadius: BorderRadius.circular(3))),
                const SizedBox(height: 6),
                Text('${i + 1}. ${libelles[i]}',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: actuel ? FontWeight.w700 : FontWeight.w500,
                        color: (fait || actuel) ? Couleurs.encre : Couleurs.texteDoux)),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class _Bandeau extends StatelessWidget {
  final String texte;
  final Color fond;
  final Color couleur;
  final IconData icone;
  const _Bandeau({required this.texte, required this.fond, required this.couleur, required this.icone});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, color: couleur, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(texte, style: TextStyle(color: couleur))),
        ],
      ),
    );
  }
}
