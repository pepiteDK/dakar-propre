import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../models/commune.dart';
import '../../models/signalement.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import '../../services/position_service.dart';
import '../../services/signalement_service.dart';
import '../../services/verification_photo_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/communs.dart';
import 'position_manuelle_page.dart';

/// Écran 4 des maquettes : photo(s) + position + type + description, puis envoi.
/// La position est demandée À CHAQUE signalement (le citoyen peut être à Kermel à 11 h et aux HLM à 20 h).
class SignalerPage extends StatefulWidget {
  const SignalerPage({super.key});

  @override
  State<SignalerPage> createState() => _SignalerPageState();
}

class _SignalerPageState extends State<SignalerPage> {
  static const _maxPhotos = 3;

  final _service = SignalementService();
  final _picker = ImagePicker();
  final _description = TextEditingController();
  final _repere = TextEditingController();

  final List<XFile> _photos = [];
  TypeDechet _type = TypeDechet.menagers;
  List<Commune> _communes = [];
  int? _communeId;

  // Position
  bool _rechercheGps = true;
  EtatPosition? _etatGps;
  LatLng? _position;
  int? _precision;
  bool _positionGps = true; // false = placée à la main

  bool _envoi = false;
  bool _verification = false; // contrôle de la photo en cours
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _communeId = context.read<AuthProvider>().utilisateur?.communeId;
    _chargerCommunes();
    _localiser();
  }

  @override
  void dispose() {
    _description.dispose();
    _repere.dispose();
    super.dispose();
  }

  Future<void> _chargerCommunes() async {
    try {
      final c = await AuthService().communes();
      if (mounted) setState(() => _communes = c);
    } catch (_) {/* la commune reste facultative */}
  }

  Future<void> _localiser() async {
    setState(() {
      _rechercheGps = true;
      _etatGps = null;
    });
    final r = await PositionService.positionActuelle();
    if (!mounted) return;
    setState(() {
      _rechercheGps = false;
      _etatGps = r.etat;
      if (r.etat == EtatPosition.ok) {
        _position = LatLng(r.position!.latitude, r.position!.longitude);
        _precision = r.position!.accuracy.round();
        _positionGps = true;
      }
    });
  }

  Future<void> _placerSurCarte() async {
    final choisie = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => PositionManuellePage(
          positionInitiale: _position,
          gpsRefuse: _etatGps != EtatPosition.ok,
        ),
      ),
    );
    if (choisie != null && mounted) {
      setState(() {
        _position = choisie;
        _precision = null;
        _positionGps = false;
      });
    }
  }

  Future<void> _ajouterPhoto(ImageSource source) async {
    try {
      // Photo réduite (1600 px, qualité 80) : envoi plus rapide, toujours lisible
      final photo = await _picker.pickImage(source: source, maxWidth: 1600, imageQuality: 80);
      if (photo == null || !mounted) return;

      setState(() => _verification = true);
      final controle = await VerificationPhotoService.verifier(photo);
      if (!mounted) return;
      setState(() => _verification = false);

      if (controle.acceptee) {
        setState(() => _photos.add(photo));
      } else {
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            icon: const Icon(Icons.no_photography_outlined, color: Couleurs.rouge, size: 36),
            title: const Text('Photo refusée'),
            content: Text('${controle.raison}\n\n'
                "Photographie uniquement le dépôt d'ordures, sans personne dans le cadre."),
            actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Reprendre une photo'))],
          ),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _verification = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Impossible d'ouvrir l'appareil photo ou la galerie.")),
        );
      }
    }
  }

  Future<void> _envoyer() async {
    if (_photos.isEmpty) {
      setState(() => _erreur = 'Ajoute au moins une photo du dépôt.');
      return;
    }
    if (_position == null) {
      setState(() => _erreur = 'Indique la position du dépôt.');
      return;
    }

    setState(() {
      _envoi = true;
      _erreur = null;
    });
    try {
      final cree = await _service.creer(
        typeDechet: _type,
        latitude: _position!.latitude,
        longitude: _position!.longitude,
        precisionM: _precision,
        positionGps: _positionGps,
        description: _description.text.trim(),
        adresse: _repere.text.trim(),
        communeId: _communeId,
        photos: _photos,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Signalement ${cree.reference} envoyé. Merci !')),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  Widget _titreSection(String texte) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(texte, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.white, title: const Text('Nouveau signalement')),
      body: SafeArea(
        child: LargeurMobile(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              _titreSection('1. Photo du dépôt (${_photos.length}/$_maxPhotos)'),
              _zonePhotos(),
              _titreSection('2. Position du dépôt'),
              _zonePosition(),
              _titreSection('3. Type de déchets'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: TypeDechet.values.map((t) {
                  final choisi = t == _type;
                  return ChoiceChip(
                    label: Text(t.libelle),
                    selected: choisi,
                    onSelected: (_) => setState(() => _type = t),
                    selectedColor: Couleurs.vert,
                    labelStyle: TextStyle(
                        color: choisi ? Colors.white : Couleurs.encre, fontWeight: choisi ? FontWeight.w700 : FontWeight.w500),
                    showCheckmark: false,
                  );
                }).toList(),
              ),
              _titreSection('4. Commune et repère'),
              DropdownButtonFormField<int>(
                // La clé change quand la liste arrive : le champ affiche alors la commune du citoyen
                key: ValueKey(_communes.length),
                initialValue: _communes.any((c) => c.id == _communeId) ? _communeId : null,
                isExpanded: true,
                hint: const Text('Commune (facultatif)'),
                items: _communes.map((c) => DropdownMenuItem(value: c.id, child: Text(c.nom))).toList(),
                onChanged: (v) => setState(() => _communeId = v),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _repere,
                maxLength: 255,
                decoration: const InputDecoration(hintText: 'Repère (facultatif)', counterText: ''),
              ),
              _titreSection('5. Description'),
              TextField(
                controller: _description,
                maxLength: 250,
                maxLines: 3,
                decoration: const InputDecoration(hintText: 'Décris le dépôt (facultatif)'),
              ),
              if (_erreur != null) ...[
                const SizedBox(height: 8),
                Text(_erreur!, style: const TextStyle(color: Couleurs.rouge, fontWeight: FontWeight.w600)),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _envoi ? null : _envoyer,
                icon: _envoi
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : const Icon(Icons.send_rounded),
                label: Text(_envoi ? 'Envoi en cours…' : 'Envoyer le signalement'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _zonePhotos() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_photos.isNotEmpty)
          SizedBox(
            height: 110,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _photos.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: FutureBuilder(
                      future: _photos[i].readAsBytes(),
                      builder: (_, snap) => snap.hasData
                          ? Image.memory(snap.data!, width: 110, height: 110, fit: BoxFit.cover)
                          : Container(width: 110, height: 110, color: Couleurs.fond),
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: Material(
                      color: Colors.black54,
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: 'Retirer cette photo',
                        visualDensity: VisualDensity.compact,
                        iconSize: 18,
                        color: Colors.white,
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _photos.removeAt(i)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (_verification)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Row(children: [
              SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5)),
              SizedBox(width: 10),
              Text('Vérification de la photo…'),
            ]),
          )
        else if (_photos.length < _maxPhotos) ...[
          if (_photos.isNotEmpty) const SizedBox(height: 10),
          // Sur téléphone : appareil photo UNIQUEMENT (photo prise sur place, pas d'image ancienne
          // ou téléchargée). La galerie n'existe que dans le navigateur, qui n'a pas d'appareil photo.
          OutlinedButton.icon(
            onPressed: () => _ajouterPhoto(kIsWeb ? ImageSource.gallery : ImageSource.camera),
            icon: Icon(kIsWeb ? Icons.photo_library_outlined : Icons.photo_camera_outlined),
            label: Text(kIsWeb ? 'Choisir une photo' : 'Prendre une photo'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
        ],
      ],
    );
  }

  Widget _zonePosition() {
    if (_rechercheGps) {
      return const Carte(
        child: Row(children: [
          SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)),
          SizedBox(width: 12),
          Text('Recherche de ta position…'),
        ]),
      );
    }

    // Position connue (GPS ou placée à la main)
    if (_position != null) {
      final texte = _positionGps
          ? 'Position GPS · précision ±${_precision ?? '?'} m'
          : 'Position placée sur la carte';
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFFEAF5EE), borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: Couleurs.vert, borderRadius: BorderRadius.circular(12)),
              child: Icon(_positionGps ? Icons.my_location : Icons.push_pin_outlined, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(texte, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('${_position!.latitude.toStringAsFixed(5)}, ${_position!.longitude.toStringAsFixed(5)}',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF3F5247))),
              ]),
            ),
            TextButton(onPressed: _placerSurCarte, child: const Text('Ajuster')),
          ],
        ),
      );
    }

    // Pas de position : GPS refusé, éteint ou en échec
    final message = switch (_etatGps) {
      EtatPosition.serviceDesactive => 'Le GPS du téléphone est désactivé.',
      EtatPosition.refusee => 'Tu as refusé de partager ta position.',
      EtatPosition.refuseeDefinitivement => "La localisation est bloquée pour l'appli.",
      _ => "Impossible d'obtenir ta position.",
    };
    final reglages = _etatGps == EtatPosition.serviceDesactive || _etatGps == EtatPosition.refuseeDefinitivement;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFFFFF6E8), borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.location_off_outlined, color: Color(0xFF7A4300)),
            const SizedBox(width: 8),
            Expanded(child: Text(message, style: const TextStyle(color: Color(0xFF7A4300), fontWeight: FontWeight.w700))),
          ]),
          const SizedBox(height: 6),
          const Text("Pas de souci : place l'épingle sur la carte à l'endroit du dépôt.",
              style: TextStyle(fontSize: 13, color: Color(0xFF3F3A2E))),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(
              onPressed: _placerSurCarte,
              icon: const Icon(Icons.push_pin_outlined),
              label: const Text('Placer sur la carte'),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            ),
            OutlinedButton(
              onPressed: () async {
                if (reglages) await PositionService.ouvrirReglages(_etatGps!);
                _localiser();
              },
              child: Text(reglages ? 'Ouvrir les réglages' : 'Réessayer'),
            ),
          ]),
        ],
      ),
    );
  }
}
