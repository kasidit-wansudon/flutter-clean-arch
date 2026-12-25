// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Clean arch';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get signIn => 'Sign in';

  @override
  String get signOut => 'Sign out';

  @override
  String get sessionExpired => 'Your session has ended. Please sign in again.';

  @override
  String get profile => 'Profile';

  @override
  String get displayName => 'Display name';

  @override
  String get editName => 'Change name';

  @override
  String get save => 'Save';

  @override
  String get retry => 'Try again';

  @override
  String savedCopy(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.yMMMd(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'May be out of date. Saved copy from $timeString.';
  }

  @override
  String get failureOffline => 'No connection to the server.';

  @override
  String get failureWrongCredentials => 'Email or password is wrong.';

  @override
  String get failureSessionOver => 'You are no longer signed in.';

  @override
  String get failureInvalidEmail => 'This is not an email address.';

  @override
  String get failureEmptyPassword => 'Enter your password.';

  @override
  String get failureInvalidName => 'A name has 1 to 80 characters.';

  @override
  String get failureServer => 'The server could not do this. Please try later.';

  @override
  String get failureUnreadable =>
      'The server sent an answer this app does not understand.';
}
