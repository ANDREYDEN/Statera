import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';
import 'package:statera/business_logic/auth/auth_bloc.dart';
import 'package:statera/business_logic/groups/groups_cubit.dart';
import 'package:statera/data/models/models.dart';
import 'package:statera/data/services/auth_service.mocks.dart';
import 'package:statera/data/services/error_service_mock.dart';
import 'package:statera/data/services/group_repository.mocks.dart';
import 'package:statera/data/services/services.dart';
import 'package:statera/data/services/user_group_repository.mocks.dart';
import 'package:statera/data/services/user_repository.mocks.dart';
import 'package:statera/ui/contacts/contact_list_item.dart';
import 'package:statera/utils/preview_helpers.dart';

class MockUser extends Mock implements User {
  String get uid =>
      super.noSuchMethod(Invocation.getter(#uid), returnValue: 'me');
}

void main() {
  runApp(ContactListItemPreview());
}

class ContactListItemPreview extends StatelessWidget {
  static const uid = 'me';

  final contactWithNoDebt = Contact(uid: 'contact_none', name: 'No Debt');
  final contactWithOutwardDebt = Contact(
    uid: 'contact_outward',
    name: 'Outward Debt',
  );
  final contactWithInwardDebt = Contact(
    uid: 'contact_inward',
    name: 'Inward Debt',
  );
  final contactWithOutwardAndInwardDebt = Contact(
    uid: 'contact_both',
    name: 'All Kinds of Debt',
  );

  ContactListItemPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = MockAuthService();
    final user = MockUser();
    when(user.uid).thenReturn(uid);
    when(authService.currentUser).thenReturn(user);

    final groups = [
      UserGroup(
        groupId: 'group-outward',
        name: 'Group Outward',
        balance: {
          uid: {contactWithOutwardDebt.uid: 5},
          contactWithOutwardDebt.uid: {uid: -5},
        },
      ),
      UserGroup(
        groupId: 'group-inward',
        name: 'Group Inward',
        balance: {
          uid: {contactWithInwardDebt.uid: -7},
          contactWithInwardDebt.uid: {uid: 7},
        },
      ),
      UserGroup(
        groupId: 'group-both-outward-leg',
        name: 'Group Both (outward leg)',
        balance: {
          uid: {contactWithOutwardAndInwardDebt.uid: 5},
          contactWithOutwardAndInwardDebt.uid: {uid: -5},
        },
      ),
      UserGroup(
        groupId: 'group-both-inward-leg',
        name: 'Group Both (inward leg)',
        balance: {
          uid: {contactWithOutwardAndInwardDebt.uid: -3},
          contactWithOutwardAndInwardDebt.uid: {uid: 3},
        },
      ),
    ];

    final groupRepository = MockGroupRepository();
    final userRepository = MockUserRepository();
    final userGroupRepository = MockUserGroupRepository();
    final errorService = MockErrorService();

    when(
      userGroupRepository.userGroupsStream(uid),
    ).thenAnswer((_) => Stream.value(groups));

    return CustomPreview(
      providers: [
        Provider.value(
          value: GroupsCubit(
            groupRepository,
            userRepository,
            userGroupRepository,
            errorService,
          )..load(uid),
        ),
        Provider.value(value: AuthBloc(authService)),
        Provider.value(value: PreferencesService()),
      ],
      body: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: MediaQuery.of(context).size.width / 3,
        ),
        child: Column(
          children: [
            ContactListItem(contact: contactWithNoDebt),
            ContactListItem(contact: contactWithOutwardDebt),
            ContactListItem(contact: contactWithInwardDebt),
            ContactListItem(contact: contactWithOutwardAndInwardDebt),
          ],
        ),
      ),
    );
  }
}
