import 'package:flutter_clean_arch/core/result.dart';
import 'package:flutter_clean_arch/features/auth/domain/auth_repository.dart';

class SignIn {
  const SignIn(this._auth);

  final AuthRepository _auth;

  /// Only catches slips of the finger; whether the address exists is for the
  /// server to say. The password is passed on as typed: spaces can be part of
  /// it.
  Future<Result<void>> call(String email, String password) async {
    final address = email.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+$').hasMatch(address)) {
      return const Err(Failure.invalidEmail);
    }
    if (password.isEmpty) return const Err(Failure.emptyPassword);
    return _auth.signIn(address, password);
  }
}
