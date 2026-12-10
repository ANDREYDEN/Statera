import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mockito/annotations.dart';
import 'package:statera/data/services/firestore.dart';
import 'package:statera/data/models/currency.dart';
import 'package:statera/data/value_objects/exchange_rates.dart';
import 'package:statera/utils/constants.dart';

@GenerateNiceMocks([MockSpec<CurrencyRepository>()])
class CurrencyRepository extends Firestore {
  final Map<String, double> _rateByCodeCache = {};

  CurrencyRepository(FirebaseFirestore firestoreInstance)
    : super(firestoreInstance);

  Future<List<Currency>> searchCurrencies(String query) async {
    final searchTerm = query.trim().toLowerCase();
    Query<Currency> currenciesQuery = currenciesCollection;
    if (searchTerm.isNotEmpty) {
      currenciesQuery = currenciesQuery.where(
        'searchTerms',
        arrayContains: searchTerm,
      );
    }

    final snap = await currenciesQuery
        .orderBy('sortOrder')
        .orderBy('code')
        .limit(10)
        .get();
    return snap.docs.map((doc) => doc.data()).toList();
  }

  Future<ExchangeRates> getRates(Set<String> codes) async {
    final nonBaseCodes = codes.where((code) => code != kBaseCurrencyCode);
    final rates = await Future.wait(
      nonBaseCodes.map((code) async => MapEntry(code, await _getRate(code))),
    );
    final knownRates = rates.where((entry) => entry.value != null);

    return ExchangeRates({
      for (final entry in knownRates) entry.key: entry.value!,
    });
  }

  Future<double?> _getRate(String code) async {
    if (_rateByCodeCache.containsKey(code)) {
      return _rateByCodeCache[code];
    }

    final doc = await currenciesCollection.doc(code).get();
    final rate = doc.data()?.rate;
    if (rate != null) {
      _rateByCodeCache[code] = rate;
    }
    return rate;
  }
}
