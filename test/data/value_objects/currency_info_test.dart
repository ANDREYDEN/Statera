import 'package:flutter_test/flutter_test.dart';
import 'package:statera/data/value_objects/currency_info.dart';

void main() {
  group('CurrencyInfo', () {
    group('fromFirestore', () {
      test('restores a nested currency map', () {
        final currency = CurrencyInfo.fromFirestore({'code': 'EUR', 'sign': '€'});

        expect(currency.code, 'EUR');
        expect(currency.sign, '€');
      });

      test('infers the code of a legacy record from its sign', () {
        final currency = CurrencyInfo.fromFirestore(null, legacySign: '€');

        expect(currency.code, 'EUR');
        expect(currency.sign, '€');
      });

      test('keeps an unknown legacy sign and defaults to CAD', () {
        final currency = CurrencyInfo.fromFirestore(null, legacySign: 'X');

        expect(currency.code, 'CAD');
        expect(currency.sign, 'X');
      });

      test('falls back to the code when the sign is missing', () {
        expect(CurrencyInfo.fromFirestore({'code': 'CHF'}).sign, 'CHF');
      });

      test('defaults to CAD for records without currency info', () {
        expect(CurrencyInfo.fromFirestore(null), CurrencyInfo.cad);
      });
    });

    test('prefers the nested map over a legacy sign', () {
      final currency = CurrencyInfo.fromFirestore({
        'code': 'EUR',
        'sign': '€',
      }, legacySign: '\$');

      expect(currency, const CurrencyInfo(code: 'EUR', sign: '€'));
    });

    test('writes a nested currency map', () {
      const eur = CurrencyInfo(code: 'EUR', sign: '€');

      expect(eur.toJson(), {'code': 'EUR', 'sign': '€'});
    });

    test('renders a price', () {
      const eur = CurrencyInfo(code: 'EUR', sign: '€');

      expect(eur.render(3.5), '€3.50');
    });
  });
}
