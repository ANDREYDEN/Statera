import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:statera/business_logic/auth/auth_bloc.dart';
import 'package:statera/data/enums/enums.dart';
import 'package:statera/data/models/models.dart';
import 'package:statera/ui/contact/contact_page.dart';
import 'package:statera/ui/groups/groups_builder.dart';
import 'package:statera/ui/styling/index.dart';
import 'package:statera/ui/widgets/debt_indicator.dart';
import 'package:statera/ui/widgets/user_avatar.dart';
import 'package:statera/utils/utils.dart';

class ContactListItem extends StatelessWidget {
  final Contact contact;
  final int newPaymentsCount;

  static double dimention = 60;

  const ContactListItem({
    super.key,
    required this.contact,
    this.newPaymentsCount = 0,
  });

  double _getSharedBalance(String uid, List<UserGroup> groups) {
    return groups
        .where(
          (group) => group.balance?[uid]?.containsKey(contact.uid) ?? false,
        )
        .fold(
          0.0,
          (total, group) => total + group.balance![uid]![contact.uid]!,
        );
  }

  double _getDirectionalDebt(
    String uid,
    List<UserGroup> groups,
    DebtDirection direction,
  ) {
    return groups
        .map((group) => group.getDebt(direction, uid, toUid: contact.uid))
        .fold(0.0, (total, value) => total + value);
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.select<AuthBloc, String>((authBloc) => authBloc.uid);

    return GroupsBuilder(
      builder: (context, groups, isLoading, isProcessing) {
        final balance = isLoading ? null : _getSharedBalance(uid, groups);
        final outwardDebt = _getDirectionalDebt(
          uid,
          groups,
          DebtDirection.outward,
        );
        final outwardDebtPresent = !approxEqual(outwardDebt, 0);
        final inwardDebt = _getDirectionalDebt(
          uid,
          groups,
          DebtDirection.inward,
        );
        final inwardDebtPresent = !approxEqual(inwardDebt, 0);

        return Badge.count(
          count: newPaymentsCount,
          isLabelVisible: newPaymentsCount > 0,
          child: UserAvatar(
            margin: const EdgeInsets.only(left: Spacing.m_10),
            user: CustomUser(
              uid: contact.uid,
              name: contact.name,
              photoURL: contact.photoURL,
            ),
            dimension: dimention,
            withName: true,
            namePosition: NamePosition.bottom,
            extendedWidget: Column(
              children: [
                Text(
                  '\$${balance?.toStringAsFixed(2)}',
                  style: TextStyle(fontSize: ContactListItem.dimention * 0.3),
                ),
                if (inwardDebtPresent && outwardDebtPresent)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DebtIndicator.outward(debt: outwardDebt),
                      DebtIndicator.inward(debt: inwardDebt),
                    ],
                  ),
              ],
            ),
            onTap: () => context.goNamed(
              ContactPage.name,
              pathParameters: {'contactId': contact.uid},
            ),
          ),
        );
      },
    );
  }
}
