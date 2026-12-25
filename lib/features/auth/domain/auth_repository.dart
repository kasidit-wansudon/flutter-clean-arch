import 'package:flutter_clean_arch/core/result.dart';

enum SessionStatus {
  /// The app has just started and has not looked for a saved session yet.
  unknown,
  signedOut,

  /// Signed out by the server, not by the user.
  expired,
  signedIn,
}

abstract interface class AuthRepository {
  SessionStatus get status;
  Stream<SessionStatus> get changes;

  /// Looks for a session from the last run. Works without a connection.
  Future<void> restore();
  Future<Result<void>> signIn(String email, String password);
  Future<void> signOut();
}
