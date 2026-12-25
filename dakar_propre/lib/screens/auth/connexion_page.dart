import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import 'inscription_page.dart';
import 'mot_de_passe_oublie_page.dart';

/// Écran 1 des maquettes : un seul écran de connexion pour citoyens ET administrateurs.
/// Après la connexion, main.dart ouvre l'interface correspondant au rôle.
class ConnexionPage extends StatefulWidget {
  const ConnexionPage({super.key});

  @override
  State<ConnexionPage> createState() => _ConnexionPageState();
}

class _ConnexionPageState extends State<ConnexionPage> {
  final _formKey = GlobalKey<FormState>();
  final _telephone = TextEditingController();
  final _motDePasse = TextEditingController();
  bool _enCours = false;
  bool _masquer = true;
  String? _erreur;

  @override
  void dispose() {
    _telephone.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  Future<void> _seConnecter() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _enCours = true;
      _erreur = null;
    });
    try {
      await context.read<AuthProvider>().connecter(_telephone.text.trim(), _motDePasse.text);
      // Rien d'autre à faire : AuthProvider prévient main.dart, qui change d'écran.
    } on ApiException catch (e) {
      setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  /// Ouvre « Mot de passe oublié » ; au retour, le numéro est pré-rempli.
  Future<void> _ouvrirMotDePasseOublie() async {
    final telephone = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => MotDePasseOubliePage(telephoneInitial: _telephone.text.trim())),
    );
    if (telephone != null && mounted) {
      setState(() {
        _telephone.text = telephone;
        _motDePasse.clear();
        _erreur = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Couleurs.vertFonce,
      body: SafeArea(
        bottom: false,
        // Sur un grand écran (navigateur, tablette) on garde une largeur de téléphone
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // En-tête vert foncé
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 40, 28, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(color: Couleurs.orange, borderRadius: BorderRadius.circular(20)),
                    child: const Icon(Icons.where_to_vote_outlined, color: Couleurs.vertFonce, size: 34),
                  ),
                  const SizedBox(height: 18),
                  const Text('Dakar Propre',
                      style: TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w800, height: 1.05)),
                  const SizedBox(height: 12),
                  const Text(
                    'Signalez les dépôts sauvages de votre quartier et suivez leur nettoyage en temps réel.',
                    style: TextStyle(color: Color(0xFFCFE3D8), fontSize: 16, height: 1.5),
                  ),
                ],
              ),
            ),
            // Feuille blanche avec le formulaire
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('Connexion', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 20),
                        const Text('Téléphone', style: TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _telephone,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(),
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Entre ton numéro' : null,
                        ),
                        const SizedBox(height: 16),
                        const Text('Mot de passe', style: TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _motDePasse,
                          obscureText: _masquer,
                          onFieldSubmitted: (_) => _seConnecter(),
                          decoration: InputDecoration(
                            suffixIcon: IconButton(
                              tooltip: _masquer ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
                              icon: Icon(_masquer ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                              onPressed: () => setState(() => _masquer = !_masquer),
                            ),
                          ),
                          validator: (v) => (v == null || v.isEmpty) ? 'Entre ton mot de passe' : null,
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _ouvrirMotDePasseOublie,
                            child: const Text('Mot de passe oublié ?', style: TextStyle(fontWeight: FontWeight.w600)),
                          ),
                        ),
                        if (_erreur != null) ...[
                          const SizedBox(height: 6),
                          _MessageErreur(_erreur!),
                        ],
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _enCours ? null : _seConnecter,
                          child: _enCours
                              ? const SizedBox(
                                  width: 22, height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                              : const Text('Se connecter'),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('Pas encore de compte ?', style: TextStyle(color: Couleurs.texteDoux)),
                            TextButton(
                              onPressed: () => Navigator.of(context)
                                  .push(MaterialPageRoute(builder: (_) => const InscriptionPage())),
                              child: const Text('Créer un compte', style: TextStyle(fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
          ),
        ),
      ),
    );
  }
}

class _MessageErreur extends StatelessWidget {
  final String message;
  const _MessageErreur(this.message);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFFFDECEA), borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: Couleurs.rouge, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: const TextStyle(color: Couleurs.rouge))),
        ],
      ),
    );
  }
}
