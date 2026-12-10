import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:statera/data/services/services.dart';

import '../../helpers.dart';

main() {
  group('CurrencyRepository', () {
    group('searchCurrencies', () {
      test('returns major currencies first without a query', () async {
        final firestore = FakeFirebaseFirestore();
        await seedCurrency(firestore, code: 'AED', name: 'UAE Dirham');
        await seedCurrency(firestore, code: 'EUR', name: 'Euro', sortOrder: 1);
        await seedCurrency(
          firestore,
          code: 'USD',
          name: 'US Dollar',
          sortOrder: 0,
        );

        final currencies = await CurrencyRepository(
          firestore,
        ).searchCurrencies('');

        expect(currencies.map((c) => c.code), ['USD', 'EUR', 'AED']);
      });

      test('returns currencies matching the query', () async {
        final firestore = FakeFirebaseFirestore();
        await seedCurrency(
          firestore,
          code: 'USD',
          name: 'US Dollar',
          sortOrder: 0,
        );
        await seedCurrency(firestore, code: 'CAD', name: 'Canadian Dollar');
        await seedCurrency(firestore, code: 'EUR', name: 'Euro', sortOrder: 1);

        final currencies = await CurrencyRepository(
          firestore,
        ).searchCurrencies(' Dollar ');

        expect(currencies.map((c) => c.code), ['USD', 'CAD']);
      });

      test('returns at most 10 currencies', () async {
        final firestore = FakeFirebaseFirestore();
        for (var i = 0; i < 12; i++) {
          await seedCurrency(firestore, code: 'C$i', name: 'Currency $i');
        }

        final currencies = await CurrencyRepository(
          firestore,
        ).searchCurrencies('');

        expect(currencies, hasLength(10));
      });
    });

    group('getRates', () {
      test('reads the rates of the given currencies', () async {
        final firestore = FakeFirebaseFirestore();
        await seedCurrency(firestore, code: 'EUR', name: 'Euro', rate: 0.5);
        await seedCurrency(firestore, code: 'GBP', name: 'Pound', rate: 0.25);

        final rates = await CurrencyRepository(firestore).getRates({'CAD', 'EUR'});

        expect(rates.rates, {'EUR': 0.5});
      });

      test('reuses each rate that was already read', () async {
        final firestore = FakeFirebaseFirestore();
        await seedCurrency(firestore, code: 'EUR', name: 'Euro', rate: 0.5);
        final currencyRepository = CurrencyRepository(firestore);
        await currencyRepository.getRates({'EUR'});
        await seedCurrency(firestore, code: 'EUR', name: 'Euro', rate: 0.9);
        await seedCurrency(firestore, code: 'GBP', name: 'Pound', rate: 0.25);

        final rates = await currencyRepository.getRates({'EUR', 'GBP'});

        expect(rates.rates, {'EUR': 0.5, 'GBP': 0.25});
      });

      test('leaves out currencies without a stored rate', () async {
        final firestore = FakeFirebaseFirestore();

        final rates = await CurrencyRepository(firestore).getRates({'EUR'});

        expect(rates.rates, isEmpty);
      });
    });
  });
}
