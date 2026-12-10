import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:statera/business_logic/auth/auth_bloc.dart';
import 'package:statera/data/enums/enums.dart';
import 'package:statera/business_logic/user/user_cubit.dart';
import 'package:statera/data/models/models.dart';
import 'package:statera/data/value_objects/aggregated_debt.dart';
import 'package:statera/ui/contact/contact_page.dart';
import 'package:statera/ui/groups/groups_builder.dart';
import 'package:statera/ui/styling/index.dart';
import 'package:statera/ui/widgets/debt_indicator.dart';
import 'package:statera/ui/widgets/aggregated_debt_builder.dart';
import 'package:statera/ui/widgets/user_avatar.dart';
import 'package:statera/utils/utils.dart';
import 'package:statera/data/value_objects/currency_info.dart';

class ContactListItem extends StatelessWidget {
  final Contact contact;
  final int newPaymentsCount;

  static double dimention = 60;

  const ContactListItem({
    super.key,
    required this.contact,
    this.newPaymentsCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final uid = context.select<AuthBloc, String>((authBloc) => authBloc.uid);
    final preferredCurrency = context.select<UserCubit, CurrencyInfo?>(
      (userCubit) => _getPreferredCurrency(userCubit.state),
    );

    return GroupsBuilder(
      builder: (context, groups, isLoading, isProcessing) {
        final outwardDebt = _getDirectionalDebt(
          uid,
          groups,
          DebtDirection.outward,
        );
        final inwardDebt = _getDirectionalDebt(
          uid,
          groups,
          DebtDirection.inward,
        );
        final debtIndicators = _buildDebtIndicators(outwardDebt, inwardDebt);

        return AggregatedDebtBuilder(
          parts: isLoading ? null : _getSharedDebtParts(uid, groups),
          preferredCurrency: preferredCurrency,
          errorBuilder: (context) => _buildAvatar(
            context,
            balanceText: '?',
            debtIndicators: debtIndicators,
          ),
          builder: (context, debt) => _buildAvatar(
            context,
            balanceText: debt?.render() ?? '...',
            debtIndicators: debtIndicators,
          ),
        );
      },
    );
  }

  Widget _buildAvatar(
    BuildContext context, {
    required String balanceText,
    required Widget? debtIndicators,
  }) {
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
              balanceText,
              style: TextStyle(fontSize: ContactListItem.dimention * 0.3),
            ),
            ?debtIndicators,
          ],
        ),
        onTap: () => context.goNamed(
          ContactPage.name,
          pathParameters: {'contactId': contact.uid},
        ),
      ),
    );
  }

  /// Shown only when debt goes both ways, so that it doesn't look settled.
  Widget? _buildDebtIndicators(double outwardDebt, double inwardDebt) {
    final outwardDebtPresent = !approxEqual(outwardDebt, 0);
    final inwardDebtPresent = !approxEqual(inwardDebt, 0);
    if (!outwardDebtPresent || !inwardDebtPresent) return null;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DebtIndicator.outward(debt: outwardDebt),
        DebtIndicator.inward(debt: inwardDebt),
      ],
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

  List<DebtPart> _getSharedDebtParts(String uid, List<UserGroup> groups) {
    return groups
        .where(
          (group) => group.balance?[uid]?.containsKey(contact.uid) ?? false,
        )
        .map(
          (group) => (
            currency: group.currency,
            amount: group.balance![uid]![contact.uid]!,
          ),
        )
        .toList();
  }

  CurrencyInfo? _getPreferredCurrency(UserState userState) {
    if (userState is! UserLoaded) return null;

    return userState.user.preferredCurrency;
  }
}
