import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:collection/collection.dart';
import 'package:statera/data/enums/enums.dart';
import 'package:statera/data/utils/mapping_utils.dart';
import 'package:statera/data/value_objects/currency.dart';

class UserGroup {
  String groupId;
  String name;
  int unmarkedExpenses;
  int memberCount;
  bool archived;
  bool pinned;
  Map<String, Map<String, double>>? balance;
  Currency currency;

  UserGroup({
    required this.groupId,
    required this.name,
    this.unmarkedExpenses = 0,
    this.memberCount = 0,
    this.archived = false,
    this.pinned = false,
    this.balance,
    Currency? currency,
  }) : currency = currency ?? Currency.usd;

  void toggleArchive() {
    if (archived) {
      archived = false;
      return;
    }

    pinned = false;
    archived = true;
  }

  double getDebt(DebtDirection debtDirection, String uid, {String? toUid}) {
    final balanceRef = balance;
    if (balanceRef == null || !balanceRef.containsKey(uid)) {
      return 0;
    }

    return balanceRef[uid]!.entries
        .where((e) => toUid == null || e.key == toUid)
        .map((e) => e.value)
        .where((v) => (v > 0) ^ (debtDirection == DebtDirection.inward))
        .sum
        .abs();
  }

  Map<String, dynamic> toFirestore() {
    return {
      'groupId': groupId,
      'name': name,
      'unmarkedExpenses': unmarkedExpenses,
      'memberCount': memberCount,
      'archived': archived,
      'pinned': pinned,
      'balance': balance,
      'currencyCode': currency.code,
      'currencySign': currency.sign,
    };
  }

  static UserGroup fromFirestore(Map<String, dynamic> data, String id) {
    assert(data['name'] is String);

    return UserGroup(
      groupId: data['groupId'],
      name: data['name'],
      unmarkedExpenses: data['unmarkedExpenses'] ?? 0,
      memberCount: data['memberCount'] ?? 0,
      archived: data['archived'] ?? false,
      pinned: data['pinned'] ?? false,
      balance: mapBalance(data['balance']),
      currency: Currency.fromFirestore(
        code: data['currencyCode'],
        sign: data['currencySign'],
      ),
    );
  }

  static UserGroup fromSnapshot(QueryDocumentSnapshot snap) {
    return fromFirestore(snap.data() as Map<String, dynamic>, snap.id);
  }
}
