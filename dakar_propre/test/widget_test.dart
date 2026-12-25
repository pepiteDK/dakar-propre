// Tests unitaires des règles de saisie (sans serveur ni téléphone).
// Lancer : flutter test
import 'package:flutter_test/flutter_test.dart';

import 'package:dakar_propre/core/validation.dart';

void main() {
  group('Mot de passe', () {
    test('accepte 8 caractères avec une majuscule et un chiffre', () {
      expect(Validation.motDePasseValide('Abcdefg1'), isTrue);
    });

    test('refuse un mot de passe trop court', () {
      expect(Validation.motDePasseValide('Abc1'), isFalse);
    });

    test('refuse un mot de passe sans majuscule', () {
      expect(Validation.motDePasseValide('abcdefg1'), isFalse);
    });

    test('refuse un mot de passe sans chiffre', () {
      expect(Validation.motDePasseValide('Abcdefgh'), isFalse);
    });
  });

  group('E-mail', () {
    test('accepte une adresse complète', () {
      expect(Validation.emailValide('nom@domaine.sn'), isTrue);
    });

    test('refuse une adresse sans @', () {
      expect(Validation.emailValide('nomdomaine.sn'), isFalse);
    });

    test('refuse une adresse sans domaine', () {
      expect(Validation.emailValide('nom@'), isFalse);
    });
  });
}
