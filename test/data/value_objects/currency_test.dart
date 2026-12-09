import 'package:flutter_test/flutter_test.dart';
import 'package:statera/data/value_objects/currency.dart';

void main() {
  group('Currency', () {
    group('fromFirestore', () {
      test('restores a nested currency map', () {
        final currency = Currency.fromFirestore({'code': 'EUR', 'sign': '€'});

        expect(currency.code, 'EUR');
        expect(currency.sign, '€');
      });

      test('infers the code of a legacy record from its sign', () {
        final currency = Currency.fromFirestore(null, legacySign: '€');

        expect(currency.code, 'EUR');
        expect(currency.sign, '€');
      });

      test('keeps an unknown legacy sign and defaults to CAD', () {
        final currency = Currency.fromFirestore(null, legacySign: 'X');

        expect(currency.code, 'CAD');
        expect(currency.sign, 'X');
      });

      test('falls back to the code when the sign is missing', () {
        expect(Currency.fromFirestore({'code': 'CHF'}).sign, 'CHF');
      });

      test('defaults to CAD for records without currency info', () {
        expect(Currency.fromFirestore(null), Currency.cad);
      });
    });

    test('parses a document from the currencies collection', () {
      final currency = Currency.fromJson({
        'code': 'EUR',
        'name': 'Euro',
        'sign': '€',
        'rate': 0.9,
      });

      expect(currency.code, 'EUR');
      expect(currency.name, 'Euro');
      expect(currency.sign, '€');
    });

    test('prefers the nested map over a legacy sign', () {
      final currency = Currency.fromFirestore({
        'code': 'EUR',
        'sign': '€',
      }, legacySign: '\$');

      expect(currency, const Currency(code: 'EUR', sign: '€'));
    });

    test('writes a nested currency map', () {
      const eur = Currency(code: 'EUR', sign: '€');

      expect(eur.toJson(), {'code': 'EUR', 'sign': '€'});
    });

    test('renders a price', () {
      const eur = Currency(code: 'EUR', sign: '€');

      expect(eur.render(3.5), '€3.50');
    });
  });
}
