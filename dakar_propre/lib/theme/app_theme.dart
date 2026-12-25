import 'package:flutter/material.dart';

/// Couleurs des maquettes Dakar Propre.
class Couleurs {
  static const vert = Color(0xFF0E7A4E);
  static const vertFonce = Color(0xFF0B3D2C);
  static const encre = Color(0xFF10231A);
  static const orange = Color(0xFFF2A33A);
  static const fond = Color(0xFFF4F6F2);
  static const champ = Color(0xFFF7F9F5);
  static const bordure = Color(0xFFD5DCD3);
  static const texteDoux = Color(0xFF5B6B62);
  static const rouge = Color(0xFFB42318);

  // Statuts : fond clair + texte foncé (lisibles même en noir et blanc)
  static const signaleFond = Color(0xFFFDEBD3), signaleTexte = Color(0xFF8A4B00), signalePoint = Color(0xFFE07B10);
  static const enCoursFond = Color(0xFFDCE8FB), enCoursTexte = Color(0xFF1D4E9E), enCoursPoint = Color(0xFF2F67C7);
  static const nettoyeFond = Color(0xFFD7F0E2), nettoyeTexte = Color(0xFF0B6B3A), nettoyePoint = Color(0xFF0E7A4E);
  static const rejeteFond = Color(0xFFEDEDED), rejeteTexte = Color(0xFF4A4A4A), rejetePoint = Color(0xFF8A8A8A);
}

class AppTheme {
  static ThemeData get clair {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: Couleurs.vert, primary: Couleurs.vert),
      scaffoldBackgroundColor: Couleurs.fond,
    );
    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: Couleurs.fond,
        foregroundColor: Couleurs.encre,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Couleurs.encre),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Couleurs.champ,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Couleurs.bordure)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Couleurs.bordure, width: 1.5)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Couleurs.vert, width: 2)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: Couleurs.vert,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
