import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_clean_arch/core/network.dart';
import 'package:flutter_clean_arch/core/result.dart';
import 'package:flutter_clean_arch/core/ttl_cache.dart';
import 'package:flutter_clean_arch/features/config/data/config_repository_impl.dart';
import 'package:flutter_clean_arch/features/config/domain/app_config.dart';
import 'package:flutter_clean_arch/features/profile/data/profile_repository_impl.dart';
import 'package:flutter_clean_arch/features/profile/domain/profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';

import '../tool/mock_api.dart';
import 'support.dart';

const me = '/api/v1/users/me';
const config = '/api/v1/config';

class _FullDisk extends Fake implements Box<String> {
  @override
  Future<void> put(Object? key, String value) =>
      throw const FileSystemException('No space left on device');
}

void main() {
  late TestClock clock;
  late MockTransport server;
  late Box<String> box;
  late TtlCache cache;
  late Dio dio;

  setUp(() async {
    clock = TestClock();
    server = MockTransport(MockApi(now: clock.now));
    box = await memoryBox();
    cache = TtlCache(box, now: clock.now);
    dio = createDio(Uri.parse('https://api.test'))..httpClientAdapter = server;
  });

  group('TtlCache', () {
    const minute = Duration(minutes: 1);
    CacheEntry<Object?>? read() => cache.get('k', (json) => json);
    Future<void> put() => cache.put(cache.ticket(), 'k', {'a': 1}, ttl: minute);

    test(
      'an entry is fresh until its time is up, and then still there',
      () async {
        await put();
        clock.advance(minute - const Duration(milliseconds: 1));
        expect(read()!.isFresh, isTrue);
        clock.advance(const Duration(milliseconds: 1));
        expect(read()!.isFresh, isFalse);
        expect(read()!.data, {'a': 1});
      },
    );

    test('an entry from the future is not fresh', () async {
      await put();
      clock.advance(const Duration(days: -365));
      expect(read()!.isFresh, isFalse);
    });

    test('unreadable entries count as absent', () async {
      for (final broken in ['', '{', '[]', '{"saved": "x"}', '{"data": {}}']) {
        await box.put('k', broken);
        expect(read(), isNull, reason: broken);
      }
    });

    test('drops an answer to a question from before it was cleared', () async {
      final ticket = cache.ticket();
      await cache.clear();
      await cache.put(ticket, 'k', {'a': 1}, ttl: minute);
      expect(read(), isNull);
    });
  });

  group('profile', () {
    const ada = '{"id": 1, "email": "ada@example.com", "display_name": "Ada"}';
    late ProfileRepository profiles;

    setUp(() {
      profiles = ProfileRepositoryImpl(dio, cache);
      server.overrides[me] = (200, ada);
    });

    Matcher ok(Profile profile) =>
        isA<Ok<Profile>>().having((r) => r.value, 'value', profile);
    Matcher err(Failure failure) =>
        isA<Err<Profile>>().having((r) => r.failure, 'failure', failure);

    test('comes from the last visit when the server is away', () async {
      final visit = clock.time;
      expect(
        await profiles.load(),
        ok(const Profile(email: 'ada@example.com', displayName: 'Ada')),
      );
      clock.advance(const Duration(days: 6));
      final copy = ok(
        Profile(email: 'ada@example.com', displayName: 'Ada', savedAt: visit),
      );
      server.offline = true;
      expect(await profiles.load(), copy);
      server
        ..offline = false
        ..overrides[me] = (503, '{}');
      expect(await profiles.load(), copy);
      server.overrides[me] = (200, '<html>Welcome to our Wi-Fi</html>');
      expect(await profiles.load(), copy);

      clock.advance(const Duration(days: 1));
      expect(await profiles.load(), err(Failure.unreadable));
    });

    test('is shown even when the disk is full', () async {
      profiles = ProfileRepositoryImpl(dio, TtlCache(_FullDisk()));
      expect(
        await profiles.load(),
        ok(const Profile(email: 'ada@example.com', displayName: 'Ada')),
      );
    });

    test('is not shown from the copy when the session is over', () async {
      await profiles.load();
      server.overrides[me] = (401, '{}');
      expect(await profiles.load(), err(Failure.sessionOver));
    });

    test('saved in the form of another version is no copy', () async {
      await cache.put(cache.ticket(), 'profile', {
        'id': 1,
        'mail': 'ada@example.com',
      }, ttl: const Duration(days: 7));
      server.offline = true;
      expect(await profiles.load(), err(Failure.offline));
    });

    test('of one user is never saved for the next', () async {
      final answer = Completer<void>();
      server.beforeAnswer = (_) => answer.future;
      final loading = profiles.load();
      await pumpEventQueue();
      await cache.clear(); // what signing out does
      answer.complete();
      await loading;
      expect(box.isEmpty, isTrue);
    });

    test('that makes no sense is a failure, not a crash', () async {
      for (final body in [
        '<html>Welcome to our Wi-Fi</html>',
        '{"broken',
        '[]',
        '{"id": 1, "email": null, "display_name": "Ada"}',
      ]) {
        server.overrides[me] = (200, body);
        expect(await profiles.load(), err(Failure.unreadable), reason: body);
      }
      expect(box.isEmpty, isTrue);
    });

    test('names are checked before the server sees them', () async {
      final rename = RenameProfile(profiles);
      for (final name in ['', '  \n ', 'x' * 81]) {
        expect(await rename(name), err(Failure.invalidName));
      }
      expect(server.log, isEmpty);
      await rename('  Ada   Lovelace ');
      expect(server.log, ['200 PUT $me']);
      // Characters are counted, not the two units that Dart needs for this one.
      expect(await rename('\u{1F98A}' * 80), isA<Ok<Profile>>());
    });
  });

  group('config', () {
    late ConfigRepository configs;
    setUp(() => configs = ConfigRepositoryImpl(dio, cache));

    test('is asked for again only when the copy is too old', () async {
      server.api.config['maintenance_message'] = 'Tonight at ten';
      const tonight = AppConfig(maintenanceMessage: 'Tonight at ten');
      expect(await configs.load(), tonight);
      server.api.config['maintenance_message'] = null;
      clock.advance(const Duration(minutes: 9));
      expect(await configs.load(), tonight);
      expect(server.count('200 GET $config'), 1);

      clock.advance(const Duration(minutes: 1));
      server.offline = true;
      expect(await configs.load(), tonight, reason: 'old beats nothing');
      server.offline = false;
      expect(await configs.load(), const AppConfig());
    });

    test('falls back to the defaults', () async {
      await cache.put(cache.ticket(), 'config', {
        'profile_editing': 'a form of another version',
      }, ttl: const Duration(minutes: 10));
      server.offline = true;
      expect(await configs.load(), const AppConfig());
      server
        ..offline = false
        ..overrides[config] = (200, '{"profile_editing": "maybe"}');
      expect(await configs.load(), const AppConfig());
      server.overrides[config] = (200, '{}');
      expect(await configs.load(), const AppConfig());
    });
  });
}
