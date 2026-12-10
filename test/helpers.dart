import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:statera/business_logic/auth/auth_bloc.dart';
import 'package:statera/business_logic/expense/expense_bloc.dart';
import 'package:statera/business_logic/expense/impersonation_cubit.dart';
import 'package:statera/business_logic/expenses/expenses_cubit.dart';
import 'package:statera/business_logic/group/group_cubit.dart';
import 'package:statera/business_logic/layout/layout_state.dart';
import 'package:statera/data/models/models.dart';
import 'package:statera/data/services/auth_service.mocks.dart';
import 'package:statera/data/services/coordination_repository.mocks.dart';
import 'package:statera/data/services/error_service_mock.dart';
import 'package:statera/data/services/expense_service.mocks.dart';
import 'package:statera/data/services/feature_service.mocks.dart';
import 'package:statera/data/services/group_repository.mocks.dart';
import 'package:statera/data/services/payment_service.mocks.dart';
import 'package:statera/data/services/services.dart';
import 'package:statera/data/services/user_expense_repository.mocks.dart';
import 'package:statera/data/services/user_repository.mocks.dart';
import 'package:statera/ui/platform_context.dart';

class MockUser extends Mock implements User {
  String get uid =>
      super.noSuchMethod(Invocation.getter(#uid), returnValue: 'foo');
  String get displayName =>
      super.noSuchMethod(Invocation.getter(#displayName), returnValue: 'Foo');
}

final defaultGroupService = MockGroupRepository();
final defaultExpenseService = MockExpenseService();
final defaultUserExpenseRepository = MockUserExpenseRepository();
final defaultUserRepository = MockUserRepository();
final defaultAuthService = MockAuthService();
final defaultPaymentService = MockPaymentService();
final defaultCoordinationRepository = MockCoordinationRepository();
final defaultCurrentUser = MockUser();
final defaultCurrentUserId = 'foo';
final defaultGroup = Group(
  id: 'group_foo',
  name: 'Group Foo',
  members: [CustomUser(uid: defaultCurrentUserId, name: 'Foo')],
);

Future<void> customPump(
  Widget widget,
  WidgetTester tester, {
  ExpenseService? expenseService,
  UserExpenseRepository? userExpenseRepository,
  GroupRepository? groupService,
  PaymentService? paymentService,
  CoordinationRepository? coordinationRepository,
  UserRepository? userRepository,
  AuthService? authService,
  FeatureService? featureService,
  String? currentUserId,
  Group? group,
  List<Expense>? expenses,
  Expense? selectedExpense,
  PlatformContext? platformContext,
  List<SingleChildWidget>? extraProviders,
}) async {
  when(
    defaultCurrentUser.uid,
  ).thenReturn(currentUserId ?? defaultCurrentUserId);
  when(defaultAuthService.currentUser).thenAnswer((_) => defaultCurrentUser);

  when(
    defaultUserExpenseRepository.listenForRelatedExpenses(
      any,
      any,
      quantity: anyNamed('quantity'),
      stages: anyNamed('stages'),
    ),
  ).thenAnswer((_) => Stream.fromIterable([expenses ?? []]));
  when(
    defaultGroupService.groupStream(any),
  ).thenAnswer((_) => Stream.fromIterable([group]));

  final featureServiceMock = MockFeatureService();
  when(featureServiceMock.debtRedirectionEnabled).thenReturn(true);
  when(featureServiceMock.authorAssigneeDecisionsEnabled).thenReturn(true);

  expenseService ??= defaultExpenseService;
  final expenseBloc = ExpenseBloc(
    expenseService,
    coordinationRepository ?? defaultCoordinationRepository,
  );
  if (selectedExpense != null) {
    when(
      expenseService.expenseStream(any),
    ).thenAnswer((_) => Stream.value(selectedExpense));
    expenseBloc.load(selectedExpense.id);
  }

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider(create: (_) => platformContext ?? PlatformContext()),
        Provider(create: (_) => LayoutState.narrow()),
        Provider(create: (_) => featureService ?? featureServiceMock),
        Provider(create: (_) => expenseService),
        BlocProvider(create: (_) => expenseBloc),
        BlocProvider(create: (_) => ImpersonationCubit()),
        BlocProvider(
          create: (context) => GroupCubit(
            groupService ?? defaultGroupService,
            expenseService!,
            userRepository ?? defaultUserRepository,
            MockErrorService(),
          )..load((group ?? defaultGroup).id),
        ),
        BlocProvider(
          create: (context) => ExpensesCubit(
            group?.id ?? defaultGroup.id,
            currentUserId ?? defaultCurrentUserId,
            userExpenseRepository ?? defaultUserExpenseRepository,
            expenseService!,
            groupService ?? defaultGroupService,
            coordinationRepository ?? defaultCoordinationRepository,
          )..load(),
        ),
        BlocProvider(
          create: (context) => AuthBloc(authService ?? defaultAuthService),
        ),
        ...extraProviders ?? [],
      ],
      child: MaterialApp(home: Scaffold(body: widget)),
    ),
  );
}

Expense createFinalizedExpense({required String authorUid}) {
  final finalizedExpense = Expense(name: 'finalized', authorUid: authorUid);
  finalizedExpense.finalizedDate = DateTime.now();
  return finalizedExpense;
}

Expense createPendingExpense({required String authorUid}) {
  final pendingExpense = Expense(name: 'pending', authorUid: authorUid);
  final completeItem = SimpleItem(name: 'Banana', value: 0.5);
  completeItem.assignees.add(AssigneeDecision(uid: authorUid, parts: 1));
  pendingExpense.items.add(completeItem);
  return pendingExpense;
}

Expense createNotMarkedExpense({required String authorUid}) {
  final notMarkedExpense = Expense(name: 'not_marked', authorUid: authorUid);
  final incompleteItem = SimpleItem(name: 'Apple', value: 0.5);
  incompleteItem.assignees.add(AssigneeDecision(uid: authorUid));
  notMarkedExpense.items.add(incompleteItem);
  return notMarkedExpense;
}

Future<void> seedCurrency(
  FakeFirebaseFirestore firestore, {
  required String code,
  required String name,
  String? sign,
  int sortOrder = 1000,
  double rate = 1,
}) async {
  await firestore.collection('currencies').doc(code).set({
    'code': code,
    'name': name,
    'sign': sign ?? code,
    'rate': rate,
    'sortOrder': sortOrder,
    'searchTerms': getSearchTerms(code, name),
  });
}

/// Mirrors `getSearchTerms` in the `updateCurrencies` Firebase Function.
List<String> getSearchTerms(String code, String name) {
  final phrases = [code, name, ...name.split(' ')];
  final terms = phrases.expand((phrase) {
    final lowercase = phrase.toLowerCase();
    return List.generate(
      lowercase.length,
      (i) => lowercase.substring(0, i + 1),
    );
  });
  return terms.toSet().toList();
}
