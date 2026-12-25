import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_clean_arch/app/app.dart';
import 'package:flutter_clean_arch/app/dependencies.dart';
import 'package:flutter_clean_arch/app/router.dart';
import 'package:flutter_clean_arch/core/network.dart';
import 'package:flutter_clean_arch/features/auth/domain/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce/hive_ce.dart';

import '../tool/mock_api.dart';
import 'support.dart';

/// The whole app as `main` puts it together, with a fake server, token store
/// and clock at the edges.
void main() {
  late TestClock clock;
  late MockTransport server;
  late MemoryTokenStore store;
  late Box<String> userBox;
  late Box<String> appBox;

  setUp(() async {
    clock = TestClock();
    server = MockTransport(MockApi(now: clock.now));
    store = MemoryTokenStore();
    userBox = await memoryBox();
    appBox = await memoryBox();
  });

  /// Calling this again is closing the app and opening it.
  Future<void> start(WidgetTester tester, {String? at}) async {
    final get = GetIt.asNewInstance();
    registerDependencies(
      get,
      apiUrl: Uri.parse('https://api.test'),
      tokenStore: store,
      userBox: userBox,
      appBox: appBox,
      http: server,
      now: clock.now,
    );
    await tester.pumpWidget(
      App(key: UniqueKey(), get: get, initialLocation: at),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Both taps in one frame, before the button is drawn as disabled.
  Future<void> doubleTap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tap(tester, finder);
  }

  Future<void> signIn(
    WidgetTester tester, {
    String email = 'demo@example.com',
    String password = 'demo password',
  }) async {
    await tester.enterText(find.byKey(const Key('email')), email);
    await tester.enterText(find.byKey(const Key('password')), password);
    await doubleTap(tester, find.byKey(const Key('sign-in')));
  }

  testWidgets('sign in, change the name, restart, sign out', (tester) async {
    await start(tester);
    await signIn(tester, email: 'demo');
    expect(find.text('This is not an email address.'), findsOneWidget);
    expect(server.log, isEmpty);
    await signIn(tester, password: 'wrong');
    expect(find.text('Email or password is wrong.'), findsOneWidget);
    await signIn(tester);
    expect(find.text('Demo'), findsOneWidget);
    expect(server.count('200 POST /api/v1/auth/login'), 1);

    await tap(tester, find.byTooltip('Change name'));
    expect(find.widgetWithText(TextField, 'Demo'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('name')), 'Ada');
    await doubleTap(tester, find.byKey(const Key('save')));
    expect(find.text('Ada'), findsOneWidget);
    expect(server.count('200 PUT /api/v1/users/me'), 1);

    clock.advance(const Duration(hours: 1));
    await start(tester);
    expect(find.text('Ada'), findsOneWidget, reason: 'renewed on the way');

    await tap(tester, find.byKey(const Key('sign-out')));
    expect(find.byKey(const Key('sign-in')), findsOneWidget);
    expect(find.textContaining('session has ended'), findsNothing);
    expect(store.tokens, isNull);
    expect(userBox.isEmpty, isTrue);
  });

  testWidgets('starts without a connection from the saved copy', (
    tester,
  ) async {
    await start(tester);
    await signIn(tester);
    server.offline = true;
    clock.advance(const Duration(days: 1));
    await start(tester);
    expect(find.text('Demo'), findsOneWidget);
    expect(find.textContaining('Saved copy from Jan 1, 2030'), findsOneWidget);

    server.offline = false;
    await tap(tester, find.text('Try again'));
    expect(find.text('Demo'), findsOneWidget);
    expect(find.textContaining('Saved copy'), findsNothing);
  });

  testWidgets('a session ended by the server leads back to the same page', (
    tester,
  ) async {
    await start(tester);
    await signIn(tester);
    await tap(tester, find.byTooltip('Change name'));
    server.api.revokeAll();
    await tester.enterText(find.byKey(const Key('name')), 'Ada');
    await tap(tester, find.byKey(const Key('save')));
    expect(find.textContaining('Your session has ended'), findsOneWidget);

    await signIn(
      tester,
      email: 'other@example.com',
      password: 'other password',
    );
    expect(find.byKey(const Key('name')), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Other'), findsOneWidget);
    expect(find.text('Demo'), findsNothing);
  });

  testWidgets(
    'the copy of the last user is gone when the key store lost them',
    (tester) async {
      await start(tester);
      await signIn(tester);
      store.failures = 1;
      await start(tester);
      expect(find.byKey(const Key('sign-in')), findsOneWidget);
      server.overrides['/api/v1/users/me'] = (503, '{}');
      await signIn(
        tester,
        email: 'other@example.com',
        password: 'other password',
      );
      expect(find.text('Demo'), findsNothing);
      expect(
        find.textContaining('The server could not do this'),
        findsOneWidget,
      );
    },
  );

  testWidgets('answers that come after signing out do no harm', (tester) async {
    await start(tester);
    final late = Completer<void>();
    server.beforeAnswer = (path) async {
      if (!path.contains('/auth/')) await late.future;
    };
    await tester.enterText(find.byKey(const Key('email')), 'demo@example.com');
    await tester.enterText(find.byKey(const Key('password')), 'demo password');
    await tester.tap(find.byKey(const Key('sign-in')));
    // Not pumpAndSettle: the progress bar of the profile never settles.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await tap(tester, find.byKey(const Key('sign-out')));
    late.complete();
    await tester.pumpAndSettle();
    expect(server.count('200 GET /api/v1/users/me'), 1);
    expect(server.count('200 GET /api/v1/config'), 1);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('sign-in')), findsOneWidget);
    expect(userBox.isEmpty, isTrue);
  });

  testWidgets('a link opens its page after signing in', (tester) async {
    await start(tester, at: '/name');
    expect(find.byKey(const Key('sign-in')), findsOneWidget);
    await signIn(tester);
    expect(find.byKey(const Key('name')), findsOneWidget);
  });

  testWidgets('the server can switch things off', (tester) async {
    server.api.config
      ..['profile_editing'] = false
      ..['maintenance_message'] = 'Back at noon';
    await start(tester);
    await signIn(tester);
    expect(find.text('Back at noon'), findsOneWidget);
    await tester.tap(find.byTooltip('Change name'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('name')), findsNothing);
  });

  testWidgets('speaks Thai', (tester) async {
    tester.platformDispatcher.localesTestValue = [const Locale('th')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await start(tester);
    await signIn(tester, password: 'wrong');
    expect(find.text('อีเมลหรือรหัสผ่านไม่ถูกต้อง'), findsOneWidget);
  });

  test('no text is missing in a language', () {
    Set<String> keys(String file) => {
      ...(jsonDecode(
        File('lib/l10n/$file').readAsStringSync(),
      ) as Map<String, Object?>).keys.where((key) => !key.startsWith('@')),
    };
    expect(keys('app_th.arb'), keys('app_en.arb'));
  });

  group('guardRoute', () {
    String? guard(SessionStatus status, String uri) =>
        guardRoute(status, Uri.parse(uri));

    test('keeps the wanted page through the start of the app', () {
      final starting = guard(SessionStatus.unknown, '/name?a=1&b=2')!;
      expect(guard(SessionStatus.unknown, starting), isNull);
      final signingIn = guard(SessionStatus.signedOut, starting)!;
      expect(Uri.parse(signingIn).path, '/sign-in');
      expect(guard(SessionStatus.signedOut, signingIn), isNull);
      expect(guard(SessionStatus.signedIn, signingIn), '/name?a=1&b=2');
      expect(guard(SessionStatus.signedIn, '/name'), isNull);
      expect(guard(SessionStatus.signedOut, '/'), '/sign-in');
    });

    test('does not follow a link out of the app or in circles', () {
      for (final from in [
        'https://evil.test/',
        '//evil.test/',
        'javascript:alert(1)',
        'name',
        '/sign-in',
        '/starting?from=/sign-in',
        '::',
      ]) {
        final uri = Uri(path: '/sign-in', queryParameters: {'from': from});
        expect(guardRoute(SessionStatus.signedIn, uri), '/', reason: from);
      }
    });
  });

  test('plain http is for the own machine only', () {
    for (final url in [
      'https://api.example.com',
      'http://localhost:8080',
      'http://10.0.2.2:8080',
    ]) {
      expect(parseApiUrl(url).toString(), url);
    }
    for (final url in [
      'http://api.example.com',
      'http://localhost.example.com',
      'ftp://localhost',
      'api.example.com',
      '',
    ]) {
      expect(() => parseApiUrl(url), throwsArgumentError, reason: url);
    }
  });
}
