import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mockito/annotations.dart';
import 'package:statera/data/models/models.dart';
import 'package:statera/data/services/services.dart';
import 'package:statera/data/value_objects/currency_info.dart';

part 'user_state.dart';

@GenerateNiceMocks([MockSpec<UserCubit>()])
class UserCubit extends Cubit<UserState> {
  StreamSubscription? _userSubscription;
  final UserRepository _userRepository;
  final ErrorService _errorService;

  UserCubit(this._userRepository, this._errorService) : super(UserLoading());

  void load(String? userId) {
    _userSubscription?.cancel();
    _userSubscription = _userRepository
        .userStream(userId)
        .map(
          (user) => user == null
              ? UserError(error: 'User does not exist')
              : UserLoaded(user: user),
        )
        .handleError((e) async {
          await _errorService.recordError(e, reason: 'User stream error');
          if (e is FirebaseException) {
            emit(UserError(error: 'Permission denied'));
          } else {
            emit(UserError(error: 'Something went wrong: ${e.toString()}'));
          }
        })
        .listen(emit);
  }

  Future updateName(String uid, String newName) async {
    emit(UserLoading());
    await _userRepository.updateUser(uid: uid, name: newName);
  }

  Future updatePhotoUrl(String uid, String newPhotoUrl) async {
    emit(UserLoading());
    await _userRepository.updateUser(uid: uid, photoURL: newPhotoUrl);
  }

  void updatePaymentInfo(String uid, String newPaymentInfo) {
    emit(UserLoading());
    _userRepository.updateUser(uid: uid, paymentInfo: newPaymentInfo);
  }

  Future<void> updatePreferredCurrency(String uid, CurrencyInfo? currency) {
    return _userRepository.updatePreferredCurrency(
      uid: uid,
      currency: currency,
    );
  }

  @override
  Future<void> close() {
    _userSubscription?.cancel();
    return super.close();
  }
}
