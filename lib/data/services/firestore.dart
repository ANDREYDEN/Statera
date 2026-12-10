import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:statera/data/models/models.dart';

class Firestore {
  late FirebaseFirestore firestore;

  Firestore(FirebaseFirestore firestoreInstance) {
    firestore = firestoreInstance;
  }

  CollectionReference get expensesCollection =>
      firestore.collection('expenses');

  CollectionReference<Group> get groupsCollection => firestore
      .collection('groups')
      .withConverter<Group>(
        fromFirestore: (snapshot, _) => Group.fromSnapshot(snapshot),
        toFirestore: (group, _) => group.toFirestore(),
      );

  CollectionReference get paymentsCollection =>
      firestore.collection('payments');

  CollectionReference<Currency> get currenciesCollection => firestore
      .collection('currencies')
      .withConverter<Currency>(
        fromFirestore: (snapshot, _) => Currency.fromJson(snapshot.data()!),
        toFirestore: (currency, _) =>
            throw UnsupportedError('Currencies are read-only'),
      );

  CollectionReference<CustomUser> get usersCollection => firestore
      .collection('users')
      .withConverter<CustomUser>(
        fromFirestore: (snapshot, _) => CustomUser.fromFirestore(
          snapshot.data() as Map<String, dynamic>,
          uid: snapshot.id,
        ),
        toFirestore: (customUser, _) =>
            customUser.toFirestore(includeUid: false),
      );

  CollectionReference getUserGroupsCollection(String uid) =>
      usersCollection.doc(uid).collection('groups');

  DocumentReference getUserGroup(String uid, String groupId) =>
      usersCollection.doc(uid).collection('groups').doc(groupId);

  CollectionReference<Contact> getContactsCollection(String uid) =>
      usersCollection
          .doc(uid)
          .collection('contacts')
          .withConverter<Contact>(
            fromFirestore: (snapshot, _) => Contact.fromSnapshot(snapshot),
            toFirestore: (contact, _) => contact.toJson(),
          );

  Query expensesQuery({
    String? groupId,
    String? assigneeId,
    String? unmarkedAssigneeId,
    String? authorId,
    bool? finalized,
  }) {
    var query = expensesCollection.where('groupId', isEqualTo: groupId);

    if (assigneeId != null) {
      query = query.where('assigneeIds', arrayContains: assigneeId);
    }

    if (authorId != null) {
      query = query.where('authorUid', isEqualTo: authorId);
    }

    if (unmarkedAssigneeId != null) {
      query = query.where(
        'unmarkedAssigneeIds',
        arrayContains: unmarkedAssigneeId,
      );
    }

    if (finalized != null) {
      if (finalized) {
        query = query.where('finalizedDate', isNull: false);
      } else {
        query = query.where('finalizedDate', isNull: true);
      }
    }

    return query;
  }

  Stream<List<Expense>> queryToExpensesStream(Query query) {
    return query.snapshots().map<List<Expense>>(
      (snap) => snap.docs.map((doc) => Expense.fromSnapshot(doc)).toList(),
    );
  }
}
