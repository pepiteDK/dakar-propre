/// Petites fonctions d'affichage en français (dates, libellés).
class Format {
  static const _mois = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];

  static String _deuxChiffres(int n) => n.toString().padLeft(2, '0');

  /// « Aujourd'hui, 09:12 », « Hier, 18:40 », « 12 déc. », « 12 déc. 2025 »
  static String date(DateTime d) {
    final maintenant = DateTime.now();
    final aujourdhui = DateTime(maintenant.year, maintenant.month, maintenant.day);
    final jour = DateTime(d.year, d.month, d.day);
    final heure = '${_deuxChiffres(d.hour)}:${_deuxChiffres(d.minute)}';
    final ecart = aujourdhui.difference(jour).inDays;
    if (ecart == 0) return "Aujourd'hui, $heure";
    if (ecart == 1) return 'Hier, $heure';
    final base = '${d.day} ${_mois[d.month - 1]}';
    return d.year == maintenant.year ? base : '$base ${d.year}';
  }

  /// « 12 déc. à 18:05 »
  static String dateHeure(DateTime d) =>
      '${d.day} ${_mois[d.month - 1]} à ${_deuxChiffres(d.hour)}:${_deuxChiffres(d.minute)}';

  /// « Il y a 25 min », « Il y a 3 h », sinon la date
  static String ilYa(DateTime d) {
    final ecart = DateTime.now().difference(d);
    if (ecart.inMinutes < 1) return "À l'instant";
    if (ecart.inMinutes < 60) return 'Il y a ${ecart.inMinutes} min';
    if (ecart.inHours < 24) return 'Il y a ${ecart.inHours} h';
    return date(d);
  }

  static DateTime lireDate(dynamic valeur) => DateTime.parse(valeur as String);
}
