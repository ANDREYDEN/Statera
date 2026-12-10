import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:statera/data/models/models.dart';
import 'package:statera/data/services/error_service_mock.dart';
import 'package:statera/data/services/services.dart';
import 'package:statera/data/value_objects/currency_info.dart';
import 'package:statera/ui/contact/contact_page.dart';

import '../../helpers.dart';

const currentUid = 'me';
const contactUid = 'contact';
const eur = CurrencyInfo(code: 'EUR', sign: '€');

void main() {
  group('ContactPage', () {
    late FakeFirebaseFirestore firestore;

    setUp(() {
      firestore = FakeFirebaseFirestore();
    });

    group('total debt', () {
      testWidgets('sums debt that is in a single currency', (tester) async {
        await seedUsers(firestore);
        await seedGroup(firestore, 'owing', owedToContact: 30);
        await seedGroup(firestore, 'owed', owedToContact: -20);
        await pumpContactPage(tester, firestore);

        expect(find.text('\$10.00'), findsOneWidget);
      });

      testWidgets('converts debt into the most common currency', (
        tester,
      ) async {
        await seedUsers(firestore);
        await seedRates(firestore);
        await seedGroup(firestore, 'eur1', owedToContact: 10, currency: eur);
        await seedGroup(firestore, 'eur2', owedToContact: 10, currency: eur);
        await seedGroup(firestore, 'cad', owedToContact: 10);
        await pumpContactPage(tester, firestore);

        expect(find.text('≈€25.00'), findsOneWidget);
      });

      testWidgets('converts debt into the preferred currency', (tester) async {
        await seedUsers(firestore, preferredCurrencyCode: 'CAD');
        await seedRates(firestore);
        await seedGroup(firestore, 'eur', owedToContact: 10, currency: eur);
        await pumpContactPage(tester, firestore);

        expect(find.text('≈\$20.00'), findsOneWidget);
      });

      testWidgets('shows an error when exchange rates are unavailable', (
        tester,
      ) async {
        await seedUsers(firestore);
        await seedGroup(firestore, 'eur', owedToContact: 10, currency: eur);
        await seedGroup(firestore, 'cad', owedToContact: 10);
        await pumpContactPage(tester, firestore);

        expect(find.text('Unable to convert currencies'), findsOneWidget);
      });
    });

    group('settling debt', () {
      testWidgets(
        'creates a payment and settles balance in every group with a non-zero balance',
        (tester) async {
          await seedUsers(firestore);
          await seedGroup(firestore, 'owing', owedToContact: 30);
          await seedGroup(firestore, 'owed', owedToContact: -20);
          await seedGroup(firestore, 'even', owedToContact: 0);
          await pumpContactPage(tester, firestore);

          await settleDebt(tester);

          final payments = await getPayments(firestore);
          expect(payments, hasLength(2));

          final owingPayment = payments.singleWhere(
            (payment) => payment['groupId'] == 'owing',
          );
          expect(owingPayment['payerId'], currentUid);
          expect(owingPayment['receiverId'], contactUid);
          expect(owingPayment['value'], 30);

          final owedPayment = payments.singleWhere(
            (payment) => payment['groupId'] == 'owed',
          );
          expect(owedPayment['payerId'], contactUid);
          expect(owedPayment['receiverId'], currentUid);
          expect(owedPayment['value'], 20);

          expect(await getBalance(firestore, groupId: 'owing'), 0);
          expect(await getBalance(firestore, groupId: 'owed'), 0);
        },
      );

      testWidgets('disables settling when every shared balance is zero', (
        tester,
      ) async {
        await seedUsers(firestore);
        await seedGroup(firestore, 'even', owedToContact: 0);
        await pumpContactPage(tester, firestore);
        await tester.pump(1.seconds);

        final button = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Settle Debt'),
        );
        expect(button.onPressed, isNull);
      });

      testWidgets('explains when balances across groups cancel out', (
        tester,
      ) async {
        await seedUsers(firestore);
        await seedGroup(firestore, 'owing', owedToContact: 20);
        await seedGroup(firestore, 'owed', owedToContact: -20);
        await pumpContactPage(tester, firestore);

        await tester.tap(find.text('Settle Debt'));
        await tester.pumpAndSettle();

        expect(find.textContaining('No payment is needed'), findsOneWidget);

        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();
        await tester.pumpAndSettle();

        expect(await getPayments(firestore), hasLength(2));
        expect(await getBalance(firestore, groupId: 'owing'), 0);
        expect(await getBalance(firestore, groupId: 'owed'), 0);
      });

      testWidgets('creates each payment in the currency of its group', (
        tester,
      ) async {
        await seedUsers(firestore);
        await seedRates(firestore);
        await seedGroup(firestore, 'cad', owedToContact: 30);
        await seedGroup(firestore, 'eur', owedToContact: 10, currency: eur);
        await pumpContactPage(tester, firestore);

        await settleDebt(tester);

        final payments = await getPayments(firestore);
        final eurPayment = payments.singleWhere(
          (payment) => payment['groupId'] == 'eur',
        );
        expect(eurPayment['currency']['code'], 'EUR');
        expect(eurPayment['value'], 10);
        final cadPayment = payments.singleWhere(
          (payment) => payment['groupId'] == 'cad',
        );
        expect(cadPayment['currency']['code'], 'CAD');
        expect(cadPayment['value'], 30);
      });

      testWidgets('does not create payments when cancelled', (tester) async {
        await seedUsers(firestore);
        await seedGroup(firestore, 'owing', owedToContact: 30);
        await pumpContactPage(tester, firestore);

        await tester.tap(find.text('Settle Debt'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        expect(await getPayments(firestore), isEmpty);
        expect(await getBalance(firestore, groupId: 'owing'), 30);
      });
    });

    group('removing a contact', () {
      testWidgets('removes the contact when confirmed from the actions menu', (
        tester,
      ) async {
        await seedUsers(firestore);
        final contactRepository = ContactRepository(firestore);
        await contactRepository.addContact(currentUid, contactUid);
        await pumpContactPage(tester, firestore);

        await tester.tap(find.byIcon(Icons.more_vert));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Remove contact'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Remove'));
        await tester.pumpAndSettle();

        final contacts = await contactRepository
            .listenForContacts(currentUid)
            .first;
        expect(contacts, isEmpty);
      });
    });
  });
}

Future<void> seedUsers(
  FakeFirebaseFirestore firestore, {
  String? preferredCurrencyCode,
}) async {
  await firestore.collection('users').doc(currentUid).set({
    'name': 'Me',
    if (preferredCurrencyCode != null) ...{
      'preferredCurrency': {'code': preferredCurrencyCode, 'sign': '\$'},
    },
  });
  await firestore.collection('users').doc(contactUid).set({'name': 'Contact'});
}

/// Rates are relative to CAD: 1 CAD = 0.5 EUR.
Future<void> seedRates(FakeFirebaseFirestore firestore) async {
  await seedCurrency(firestore, code: 'EUR', name: 'Euro', rate: 0.5);
}

Future<void> seedGroup(
  FakeFirebaseFirestore firestore,
  String id, {
  required double owedToContact,
  CurrencyInfo? currency,
}) async {
  final group = Group(
    currency: currency,
    id: id,
    name: 'Group $id',
    adminId: currentUid,
    members: [
      CustomUser(uid: currentUid, name: 'Me'),
      CustomUser(uid: contactUid, name: 'Contact'),
    ],
    balance: {
      currentUid: {contactUid: owedToContact},
      contactUid: {currentUid: -owedToContact},
    },
  );
  await firestore.collection('groups').doc(id).set(group.toFirestore());
}

Future<void> pumpContactPage(
  WidgetTester tester,
  FakeFirebaseFirestore firestore,
) async {
  final groupRepository = GroupRepository(firestore);

  await customPump(
    ContactPage.init(contactUid),
    tester,
    currentUserId: currentUid,
    extraProviders: [
      Provider<UserRepository>(create: (_) => UserRepository(firestore)),
      Provider<GroupRepository>(create: (_) => groupRepository),
      Provider<CoordinationRepository>(
        create: (_) => CoordinationRepository(firestore),
      ),
      Provider<PaymentService>(
        create: (_) => PaymentService(groupRepository, firestore),
      ),
      Provider<ContactRepository>(
        create: (_) => ContactRepository(firestore),
      ),
      Provider<CurrencyRepository>(create: (_) => CurrencyRepository(firestore)),
      Provider<ErrorService>(create: (_) => MockErrorService()),
    ],
  );
  await tester.pumpAndSettle();
  // let the payment list mark the loaded payments as viewed
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Future<void> settleDebt(WidgetTester tester) async {
  await tester.tap(find.text('Settle Debt'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Confirm'));
  await tester.pumpAndSettle();
  // let the payment list mark the new payments as viewed
  await tester.pumpAndSettle();
}

Future<List<Map<String, dynamic>>> getPayments(
  FakeFirebaseFirestore firestore,
) async {
  final snap = await firestore.collection('payments').get();
  return snap.docs.map((doc) => doc.data()).toList();
}

Future<double> getBalance(
  FakeFirebaseFirestore firestore, {
  required String groupId,
}) async {
  final doc = await firestore.collection('groups').doc(groupId).get();
  return Group.fromSnapshot(doc).balance[currentUid]![contactUid]!;
}
