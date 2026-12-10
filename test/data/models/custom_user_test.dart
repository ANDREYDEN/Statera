import 'package:flutter_test/flutter_test.dart';
import 'package:statera/data/models/custom_user.dart';
import 'package:statera/data/value_objects/currency_info.dart';

void main() {
  group('CustomUser', () {
    test('writes the preferred currency as a nested map', () {
      final user = CustomUser(
        uid: 'foo',
        name: 'Foo',
        preferredCurrency: const CurrencyInfo(code: 'EUR', sign: '€'),
      );

      expect(user.toFirestore()['preferredCurrency'], {
        'code': 'EUR',
        'sign': '€',
      });
    });

    test('restores the preferred currency', () {
      final user = CustomUser.fromFirestore({
        'name': 'Foo',
        'preferredCurrency': {'code': 'EUR', 'sign': '€'},
      }, uid: 'foo');

      expect(user.preferredCurrency, const CurrencyInfo(code: 'EUR', sign: '€'));
    });

    test('has no preferred currency by default', () {
      final user = CustomUser.fromFirestore({'name': 'Foo'}, uid: 'foo');

      expect(user.preferredCurrency, isNull);
    });
  });
}
