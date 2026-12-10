import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:statera/data/services/services.dart';
import 'package:statera/data/models/currency.dart';
import 'package:statera/data/value_objects/currency_info.dart';
import 'package:statera/ui/styling/index.dart';

/// Result of [showCurrencyPicker]. A null [currency] means the user picked
/// the "automatic" option.
typedef CurrencySelection = ({CurrencyInfo? currency});

/// A list tile that shows the [selected] currency and lets the user pick a
/// different one.
///
/// When [automaticLabel] is provided, the picker offers an extra option that
/// clears the selection.
class CurrencyPicker extends StatelessWidget {
  final String label;
  final CurrencyInfo? selected;
  final String? automaticLabel;
  final ValueChanged<CurrencyInfo?> onChanged;
  final EdgeInsetsGeometry? contentPadding;

  const CurrencyPicker({
    super.key,
    required this.label,
    required this.selected,
    required this.onChanged,
    this.automaticLabel,
    this.contentPadding,
  });

  @override
  Widget build(BuildContext context) {
    final selectedCurrency = selected;
    final selectionText = selectedCurrency == null
        ? automaticLabel ?? ''
        : '${selectedCurrency.code} (${selectedCurrency.sign})';

    return ListTile(
      contentPadding: contentPadding,
      title: Text(label),
      trailing: Text(selectionText),
      onTap: () async {
        final selection = await showCurrencyPicker(
          context,
          selected: selected,
          automaticLabel: automaticLabel,
        );
        if (selection == null) return;

        onChanged(selection.currency);
      },
    );
  }
}

/// Shows a dialog that searches the supported currencies.
///
/// Returns null if the dialog was dismissed.
Future<CurrencySelection?> showCurrencyPicker(
  BuildContext context, {
  CurrencyInfo? selected,
  String? automaticLabel,
}) {
  final currencyRepository = context.read<CurrencyRepository>();

  return showDialog<CurrencySelection>(
    context: context,
    builder: (_) => _CurrencyPickerDialog(
      currencyRepository: currencyRepository,
      selected: selected,
      automaticLabel: automaticLabel,
    ),
  );
}

class _CurrencyPickerDialog extends StatefulWidget {
  final CurrencyRepository currencyRepository;
  final CurrencyInfo? selected;
  final String? automaticLabel;

  const _CurrencyPickerDialog({
    required this.currencyRepository,
    required this.selected,
    required this.automaticLabel,
  });

  @override
  State<_CurrencyPickerDialog> createState() => _CurrencyPickerDialogState();
}

class _CurrencyPickerDialogState extends State<_CurrencyPickerDialog> {
  static const _searchDelay = Duration(milliseconds: 300);

  late Future<List<Currency>> _currencies;
  Timer? _searchTimer;

  @override
  void initState() {
    super.initState();
    _currencies = widget.currencyRepository.searchCurrencies('');
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final automaticLabel = widget.automaticLabel;

    return AlertDialog(
      title: Text('Pick a currency'),
      contentPadding: const EdgeInsets.symmetric(vertical: Spacing.l_20),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.l_20),
              child: TextField(
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Search',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: _search,
              ),
            ),
            if (automaticLabel != null)
              ListTile(
                title: Text(automaticLabel),
                selected: widget.selected == null,
                onTap: () => Navigator.of(context).pop((currency: null)),
              ),
            Flexible(child: _buildResults()),
          ],
        ),
      ),
    );
  }

  Widget _buildResults() {
    return FutureBuilder<List<Currency>>(
      future: _currencies,
      builder: (context, snap) {
        final currencies = snap.data;
        if (snap.hasError) {
          return _buildMessage('Failed to load currencies');
        }
        if (currencies == null) {
          return const Padding(
            padding: EdgeInsets.all(Spacing.l_20),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (currencies.isEmpty) return _buildMessage('No currencies found');

        return ListView(
          shrinkWrap: true,
          children: [
            for (final currency in currencies)
              ListTile(
                title: Text('${currency.code} - ${currency.name}'),
                trailing: Text(currency.sign),
                selected: currency.code == widget.selected?.code,
                onTap: () => Navigator.of(context).pop((currency: currency.info)),
              ),
          ],
        );
      },
    );
  }

  Widget _buildMessage(String message) {
    return Padding(
      padding: const EdgeInsets.all(Spacing.l_20),
      child: Text(message),
    );
  }

  void _search(String query) {
    _searchTimer?.cancel();
    _searchTimer = Timer(_searchDelay, () {
      setState(() {
        _currencies = widget.currencyRepository.searchCurrencies(query);
      });
    });
  }
}
