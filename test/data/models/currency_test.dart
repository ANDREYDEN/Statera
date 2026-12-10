import 'package:flutter_test/flutter_test.dart';
import 'package:statera/data/models/currency.dart';
import 'package:statera/data/value_objects/currency_info.dart';

void main() {
  group('Currency', () {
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
      expect(currency.rate, 0.9);
    });

    test('falls back to the code when the sign is missing', () {
      final currency = Currency.fromJson({
        'code': 'AED',
        'name': 'UAE Dirham',
        'rate': 3,
      });

      expect(currency.sign, 'AED');
    });

    test('exposes the info stored on other documents', () {
      const currency = Currency(code: 'EUR', name: 'Euro', sign: '€', rate: 1);

      expect(currency.info, const CurrencyInfo(code: 'EUR', sign: '€'));
    });
  });
}
