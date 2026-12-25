import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_clean_arch/core/result.dart';
import 'package:flutter_clean_arch/features/auth/domain/sign_in.dart';

typedef SignInState = ({bool busy, Failure? failure});

/// Success is no state of the form: the session changes, and the router reacts.
class SignInCubit extends Cubit<SignInState> {
  SignInCubit(this._signIn) : super((busy: false, failure: null));

  final SignIn _signIn;

  Future<void> submit(String email, String password) async {
    if (state.busy) return;
    emit((busy: true, failure: null));
    final result = await _signIn(email, password);
    if (isClosed) return;
    emit((
      busy: false,
      failure: switch (result) {
        Ok() => null,
        Err(:final failure) => failure,
      },
    ));
  }
}
