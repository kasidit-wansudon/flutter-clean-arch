import 'package:flutter_clean_arch/core/result.dart';
import 'package:flutter_clean_arch/l10n/app_localizations.dart';

extension FailureText on AppLocalizations {
  String failure(Failure failure) => switch (failure) {
    Failure.offline => failureOffline,
    Failure.wrongCredentials => failureWrongCredentials,
    Failure.sessionOver => failureSessionOver,
    Failure.invalidEmail => failureInvalidEmail,
    Failure.emptyPassword => failureEmptyPassword,
    Failure.invalidName => failureInvalidName,
    Failure.server => failureServer,
    Failure.unreadable => failureUnreadable,
  };
}
