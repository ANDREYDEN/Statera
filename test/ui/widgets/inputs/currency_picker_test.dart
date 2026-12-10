import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:statera/data/services/services.dart';
import 'package:statera/data/value_objects/currency_info.dart';
import 'package:statera/ui/widgets/inputs/currency_picker.dart';

import '../../../helpers.dart';

void main() {
  group('CurrencyPicker', () {
    testWidgets('shows the top 10 currencies without a filter', (tester) async {
      final firestore = FakeFirebaseFirestore();
      for (var i = 0; i < 12; i++) {
        await seedCurrency(firestore, code: 'C$i', name: 'Currency $i');
      }
      await seedCurrency(
        firestore,
        code: 'USD',
        name: 'US Dollar',
        sortOrder: 0,
      );
      // fit all results on the screen
      tester.view.physicalSize = const Size(1080, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpCurrencyPicker(tester, firestore);

      await openPicker(tester);

      expect(find.text('USD - US Dollar'), findsOneWidget);
      expect(find.textContaining('Currency '), findsNWidgets(9));
    });

    testWidgets('filters currencies by code or name', (tester) async {
      final firestore = FakeFirebaseFirestore();
      await seedCurrency(
        firestore,
        code: 'USD',
        name: 'US Dollar',
        sortOrder: 0,
      );
      await seedCurrency(firestore, code: 'EUR', name: 'Euro', sortOrder: 1);
      await seedCurrency(firestore, code: 'CAD', name: 'Canadian Dollar');
      await pumpCurrencyPicker(tester, firestore);
      await openPicker(tester);

      await search(tester, 'dol');

      expect(find.text('USD - US Dollar'), findsOneWidget);
      expect(find.text('CAD - Canadian Dollar'), findsOneWidget);
      expect(find.text('EUR - Euro'), findsNothing);
    });

    testWidgets('shows a message when nothing matches', (tester) async {
      final firestore = FakeFirebaseFirestore();
      await seedCurrency(firestore, code: 'EUR', name: 'Euro');
      await pumpCurrencyPicker(tester, firestore);
      await openPicker(tester);

      await search(tester, 'xyz');

      expect(find.text('No currencies found'), findsOneWidget);
    });

    testWidgets('selects a currency', (tester) async {
      final firestore = FakeFirebaseFirestore();
      await seedCurrency(firestore, code: 'EUR', name: 'Euro', sign: '€');
      final selected = <CurrencyInfo?>[];
      await pumpCurrencyPicker(tester, firestore, onChanged: selected.add);
      await openPicker(tester);

      await tester.tap(find.text('EUR - Euro'));
      await tester.pumpAndSettle();

      expect(selected, [const CurrencyInfo(code: 'EUR', sign: '€')]);
    });
  });
}

Future<void> pumpCurrencyPicker(
  WidgetTester tester,
  FakeFirebaseFirestore firestore, {
  ValueChanged<CurrencyInfo?>? onChanged,
}) async {
  await customPump(
    CurrencyPicker(
      label: 'Currency',
      selected: CurrencyInfo.cad,
      onChanged: onChanged ?? (_) {},
    ),
    tester,
    extraProviders: [
      Provider<CurrencyRepository>(create: (_) => CurrencyRepository(firestore)),
    ],
  );
}

Future<void> openPicker(WidgetTester tester) async {
  await tester.tap(find.text('Currency'));
  await tester.pumpAndSettle();
}

Future<void> search(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(TextField), query);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
}
