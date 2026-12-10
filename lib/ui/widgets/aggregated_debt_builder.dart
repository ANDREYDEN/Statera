import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:statera/data/services/services.dart';
import 'package:statera/data/value_objects/aggregated_debt.dart';
import 'package:statera/data/value_objects/currency_info.dart';
import 'package:statera/data/value_objects/exchange_rates.dart';

/// Sums debt [parts] from several groups into a single currency.
///
/// Exchange rates are only read when the parts are in different currencies.
/// The [builder] receives null while [parts] or the rates are loading.
/// [errorBuilder] is used when the debt can't be converted.
class AggregatedDebtBuilder extends StatefulWidget {
  final List<DebtPart>? parts;
  final CurrencyInfo? preferredCurrency;
  final Widget Function(BuildContext context, AggregatedDebt? debt) builder;
  final WidgetBuilder errorBuilder;

  const AggregatedDebtBuilder({
    super.key,
    required this.parts,
    required this.builder,
    required this.errorBuilder,
    this.preferredCurrency,
  });

  @override
  State<AggregatedDebtBuilder> createState() => _AggregatedDebtBuilderState();
}

class _AggregatedDebtBuilderState extends State<AggregatedDebtBuilder> {
  static const _setEquality = SetEquality<String>();

  /// Kept across rebuilds so that the rates aren't reloaded unless the
  /// currencies change.
  Future<ExchangeRates>? _rates;
  Set<String>? _ratesCodes;

  @override
  Widget build(BuildContext context) {
    final parts = widget.parts;
    if (parts == null) return widget.builder(context, null);

    final currency = AggregatedDebt.resolveCurrency(
      parts,
      preferredCurrency: widget.preferredCurrency,
    );
    if (!AggregatedDebt.needsConversion(parts, currency)) {
      final debt = AggregatedDebt.from(parts, currency: currency);
      return widget.builder(context, debt);
    }

    final codes = {currency.code, ...parts.map((part) => part.currency.code)};

    return FutureBuilder<ExchangeRates>(
      future: _getRates(codes),
      builder: (context, snap) {
        final rates = snap.data;
        if (snap.hasError) return _buildError(context, snap.error!);
        if (rates == null) return widget.builder(context, null);

        return _buildConverted(context, parts, currency, rates);
      },
    );
  }

  Future<ExchangeRates> _getRates(Set<String> codes) {
    final rates = _rates;
    if (rates != null && _setEquality.equals(codes, _ratesCodes)) return rates;

    _ratesCodes = codes;
    return _rates = context.read<CurrencyRepository>().getRates(codes);
  }

  Widget _buildConverted(
    BuildContext context,
    List<DebtPart> parts,
    CurrencyInfo currency,
    ExchangeRates rates,
  ) {
    try {
      final debt = AggregatedDebt.from(
        parts,
        currency: currency,
        rates: rates,
      );
      return widget.builder(context, debt);
    } on ArgumentError catch (error) {
      return _buildError(context, error);
    }
  }

  Widget _buildError(BuildContext context, Object error) {
    context.read<ErrorService>().recordError(
      error,
      reason: 'Failed to convert aggregated debt',
    );
    return widget.errorBuilder(context);
  }
}
