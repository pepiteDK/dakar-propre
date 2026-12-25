import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../theme/app_theme.dart';
import '../../widgets/communs.dart';

/// Écran 4b des maquettes : on déplace la CARTE sous une épingle fixe au centre.
/// Sert quand le GPS est refusé, éteint ou imprécis. Renvoie la position choisie.
class PositionManuellePage extends StatefulWidget {
  final LatLng? positionInitiale;
  final bool gpsRefuse;
  const PositionManuellePage({super.key, this.positionInitiale, this.gpsRefuse = false});

  @override
  State<PositionManuellePage> createState() => _PositionManuellePageState();
}

class _PositionManuellePageState extends State<PositionManuellePage> {
  late LatLng _centre = widget.positionInitiale ?? centreDakar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Où se trouve le dépôt ?')),
      body: SafeArea(
        child: Column(
          children: [
            if (widget.gpsRefuse)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFFFF6E8), borderRadius: BorderRadius.circular(14)),
                child: const Text(
                  "Localisation non disponible : déplace la carte pour mettre l'épingle sur le dépôt. "
                  "Ta position réelle n'est pas enregistrée.",
                  style: TextStyle(fontSize: 13, color: Color(0xFF3F3A2E)),
                ),
              ),
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  FlutterMap(
                    options: MapOptions(
                      initialCenter: _centre,
                      initialZoom: widget.positionInitiale == null ? 13 : 17,
                      // À chaque déplacement, on garde le centre de la carte
                      onPositionChanged: (camera, _) => setState(() => _centre = camera.center),
                    ),
                    children: [fondDeCarte()],
                  ),
                  // Épingle fixe au centre (sa pointe = le centre de la carte)
                  const IgnorePointer(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 46),
                      child: Icon(Icons.location_pin, size: 52, color: Couleurs.vert),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: LargeurMobile(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Position choisie', style: TextStyle(fontSize: 12, color: Couleurs.texteDoux)),
                    Text('${_centre.latitude.toStringAsFixed(5)}, ${_centre.longitude.toStringAsFixed(5)}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(_centre),
                      child: const Text('Confirmer cette position'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
