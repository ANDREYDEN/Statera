import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:statera/data/exceptions/exceptions.dart';
import 'package:statera/data/models/models.dart';
import 'package:statera/data/services/services.dart';

main() {
  group('ContactRepository', () {
    const uid = 'me';

    group('addContact', () {
      test(
        "adds a contact at a document keyed by the new contact's uid",
        () async {
          // arrange
          final firestore = FakeFirebaseFirestore();
          final friend = CustomUser.fake(uid: 'friend', name: 'Friend');

          await firestore
              .collection('users')
              .doc(friend.uid)
              .set(friend.toFirestore());

          final contactRepository = ContactRepository(firestore);

          // act
          await contactRepository.addContact(uid, friend.uid);

          // assert
          final contactDoc = await firestore
              .collection('users')
              .doc(uid)
              .collection('contacts')
              .doc(friend.uid)
              .get();
          expect(contactDoc.exists, isTrue);
          expect(contactDoc.data()?['name'], friend.name);
          expect(contactDoc.data()?['uid'], friend.uid);
        },
      );

      test(
        'throws a ConflictException and does not duplicate an existing contact',
        () async {
          final firestore = FakeFirebaseFirestore();
          final friend = CustomUser.fake(uid: 'friend', name: 'Friend');
          await firestore
              .collection('users')
              .doc(uid)
              .collection('contacts')
              .doc(friend.uid)
              .set(Contact(uid: friend.uid, name: friend.name).toJson());

          final contactRepository = ContactRepository(firestore);

          await expectLater(
            contactRepository.addContact(uid, friend.uid),
            throwsA(isA<ConflictException>()),
          );

          final contactsSnap = await firestore
              .collection('users')
              .doc(uid)
              .collection('contacts')
              .get();
          expect(contactsSnap.docs, hasLength(1));
        },
      );

      test(
        'throws an EntityNotFoundException when the user does not exist',
        () {
          final contactRepository = ContactRepository(FakeFirebaseFirestore());

          expect(
            contactRepository.addContact(uid, 'missing'),
            throwsA(isA<EntityNotFoundException>()),
          );
        },
      );
    });

    group('removeContact', () {
      test('deletes the contact document', () async {
        final firestore = FakeFirebaseFirestore();
        final friend = CustomUser.fake(uid: 'friend', name: 'Friend');
        await firestore
            .collection('users')
            .doc(uid)
            .collection('contacts')
            .doc(friend.uid)
            .set(Contact(uid: friend.uid, name: friend.name).toJson());

        await ContactRepository(firestore).removeContact(uid, friend.uid);

        final contactDoc = await firestore
            .collection('users')
            .doc(uid)
            .collection('contacts')
            .doc(friend.uid)
            .get();
        expect(contactDoc.exists, isFalse);
      });

      test('does not throw when removing a contact that does not exist', () {
        final contactRepository = ContactRepository(FakeFirebaseFirestore());

        expect(contactRepository.removeContact(uid, 'missing'), completes);
      });
    });
  });
}
