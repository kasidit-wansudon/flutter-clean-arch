import 'package:flutter/material.dart';
import 'package:flutter_clean_arch/features/auth/data/token_store.dart';
import 'package:flutter_clean_arch/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:integration_test/integration_test.dart';

/// What the other tests replace: the key store, the disk and the socket. Needs
/// `tool/mock_api.dart --access-seconds 3` and a device; see the README.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a session on a real device', (tester) async {
    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
      expect(finder, findsOneWidget);
    }

    const store = SecureTokenStore();
    // Left over from a run that was interrupted.
    await store.write(null);

    await app.main();
    await waitFor(find.byKey(const Key('sign-in')));
    await tester.enterText(find.byKey(const Key('email')), 'demo@example.com');
    await tester.enterText(find.byKey(const Key('password')), 'demo password');
    await tester.tap(find.byKey(const Key('sign-in')));
    await waitFor(find.widgetWithText(ListTile, 'demo@example.com'));
    final before = (await store.read())!.refreshToken;
    final userBox = Hive.box<String>('user_cache');
    expect(userBox.containsKey('profile'), isTrue);

    // The access token expires, so saving the name has to renew it first.
    await Future<void>.delayed(const Duration(seconds: 4));
    await tester.tap(find.byTooltip('Change name'));
    await waitFor(find.byKey(const Key('name')));
    await tester.enterText(find.byKey(const Key('name')), 'Ada');
    await tester.tap(find.byKey(const Key('save')));
    await waitFor(find.widgetWithText(ListTile, 'Ada'));
    expect((await store.read())!.refreshToken, isNot(before));

    await tester.tap(find.byKey(const Key('sign-out')));
    await waitFor(find.byKey(const Key('sign-in')));
    expect(await store.read(), isNull);
    expect(userBox.isEmpty, isTrue);
  });
}
