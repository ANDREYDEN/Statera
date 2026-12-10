import 'package:statera/utils/constants.dart';

class ExchangeRates {
  final Map<String, double> rates;

  const ExchangeRates(this.rates);

  double convert(double value, {required String from, required String to}) {
    if (from == to) return value;

    return value / _getRate(from) * _getRate(to);
  }

  double _getRate(String code) {
    if (code == kBaseCurrencyCode) return 1;

    final rate = rates[code];
    if (rate == null) throw ArgumentError('No exchange rate for $code');

    return rate;
  }
}
