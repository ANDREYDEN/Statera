import 'package:flutter_test/flutter_test.dart';
import 'package:statera/data/value_objects/exchange_rates.dart';

const rates = ExchangeRates({'EUR': 0.5, 'GBP': 0.25});

void main() {
  group('ExchangeRates', () {
    test('converts from the base currency', () {
      expect(rates.convert(10, from: 'CAD', to: 'EUR'), 5);
    });

    test('converts to the base currency', () {
      expect(rates.convert(10, from: 'EUR', to: 'CAD'), 20);
    });

    test('converts between two non-base currencies', () {
      expect(rates.convert(10, from: 'EUR', to: 'GBP'), 5);
    });

    test('does not change the value for the same currency', () {
      expect(rates.convert(10, from: 'JPY', to: 'JPY'), 10);
    });

    test('throws when a rate is missing', () {
      expect(
        () => rates.convert(10, from: 'JPY', to: 'CAD'),
        throwsArgumentError,
      );
    });
  });
}
