/// Règles de saisie partagées par les formulaires.
/// Les MÊMES règles sont vérifiées par le backend : l'appli aide l'utilisateur,
/// mais c'est le serveur qui a le dernier mot (on ne fait jamais confiance au client seul).
class Validation {
  /// Mot de passe : 8 caractères minimum, au moins une majuscule et un chiffre.
  static bool assezLong(String mdp) => mdp.length >= 8;
  static bool aUneMajuscule(String mdp) => RegExp(r'[A-Z]').hasMatch(mdp);
  static bool aUnChiffre(String mdp) => RegExp(r'\d').hasMatch(mdp);
  static bool motDePasseValide(String mdp) => assezLong(mdp) && aUneMajuscule(mdp) && aUnChiffre(mdp);

  /// E-mail : quelque chose @ quelque chose . quelque chose (ex. awa@mail.com)
  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static bool emailValide(String email) => _email.hasMatch(email.trim());
}
