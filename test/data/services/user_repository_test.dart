import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:statera/data/services/services.dart';
import 'package:statera/data/value_objects/currency_info.dart';

main() {
  group('UserRepository', () {
    late FakeFirebaseFirestore firestore;
    late UserRepository userRepository;

    setUp(() {
      firestore = FakeFirebaseFirestore();
      userRepository = UserRepository(firestore);
    });

    group('tryCreateUser', () {
      test('creates a user that can be read back', () async {
        await userRepository.tryCreateUser(
          uid: 'uid',
          name: 'John',
          photoURL: 'url',
        );

        final user = await userRepository.getUser('uid');
        expect(user.uid, 'uid');
        expect(user.name, 'John');
        expect(user.photoURL, 'url');
      });

      test('does not override an existing user', () async {
        await userRepository.tryCreateUser(uid: 'uid', name: 'John');
        await userRepository.tryCreateUser(uid: 'uid', name: 'Other');

        final user = await userRepository.getUser('uid');
        expect(user.name, 'John');
      });
    });

    group('updateUser', () {
      test('updates only the provided fields', () async {
        await userRepository.tryCreateUser(uid: 'uid', name: 'John');

        await userRepository.updateUser(uid: 'uid', paymentInfo: 'my info');

        final user = await userRepository.getUser('uid');
        expect(user.name, 'John');
        expect(user.paymentInfo, 'my info');
      });
    });

    group('updatePreferredCurrency', () {
      test('sets the preferred currency', () async {
        await userRepository.tryCreateUser(uid: 'uid', name: 'John');

        await userRepository.updatePreferredCurrency(
          uid: 'uid',
          currency: const CurrencyInfo(code: 'EUR', sign: '€'),
        );

        final user = await userRepository.getUser('uid');
        expect(user.preferredCurrency, const CurrencyInfo(code: 'EUR', sign: '€'));
      });

      test('removes the preferred currency', () async {
        await firestore.collection('users').doc('uid').set({
          'name': 'John',
          'preferredCurrency': {'code': 'EUR', 'sign': '€'},
        });

        await userRepository.updatePreferredCurrency(
          uid: 'uid',
          currency: null,
        );

        final userDoc = await firestore.collection('users').doc('uid').get();
        expect(userDoc.data()!['preferredCurrency'], isNull);
      });
    });
  });
}
