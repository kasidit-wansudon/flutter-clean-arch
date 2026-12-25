import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_clean_arch/core/network.dart';
import 'package:flutter_clean_arch/core/result.dart';
import 'package:flutter_clean_arch/features/auth/data/auth_interceptor.dart';
import 'package:flutter_clean_arch/features/auth/data/auth_repository_impl.dart';
import 'package:flutter_clean_arch/features/auth/data/session.dart';
import 'package:flutter_clean_arch/features/auth/data/token_pair.dart';
import 'package:flutter_clean_arch/features/auth/data/token_store.dart';
import 'package:flutter_clean_arch/features/auth/domain/auth_repository.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/mock_api.dart';
import 'support.dart';

const me = '/api/v1/users/me';
const refresh = '/api/v1/auth/refresh';

/// The mock server ends a login when a refresh token is used twice, like real
/// servers do. That is what makes these tests strict.
void main() {
  late TestClock clock;
  late MockTransport server;
  late MemoryTokenStore store;
  late Session session;
  late Dio dio;
  late int ended;
  late Future<TokenPair> Function(String email, String password) login;

  setUp(() async {
    clock = TestClock();
    server = MockTransport(MockApi(now: clock.now));
    store = MemoryTokenStore();
    ended = 0;
    Dio connect() =>
        createDio(Uri.parse('https://api.test'))..httpClientAdapter = server;
    final api = AuthApi(connect());
    session = Session(store, refresh: api.refresh, onEnd: () async => ended++);
    login = api.login;
    dio = connect();
    dio.interceptors.add(AuthInterceptor(dio, session));
    await session.begin(await api.login('demo@example.com', 'demo password'));
    server.log.clear();
  });

  void expireAccessToken() => clock.advance(const Duration(minutes: 1));
  Matcher failsWith(int? status) => throwsA(
    isA<DioException>().having((e) => e.response?.statusCode, 'status', status),
  );

  test('requests that expire together share one renewal', () async {
    expireAccessToken();
    final answers = await Future.wait([
      for (var i = 0; i < 5; i++) dio.get<Object?>(me),
    ]);
    expect(answers.map((a) => a.statusCode), everyElement(200));
    expect(server.count('200 POST $refresh'), 1);
    expect(session.status, SessionStatus.signedIn);
  });

  test('a rejection that arrives after the renewal does not renew', () async {
    expireAccessToken();
    final late = Completer<void>();
    var first = true;
    server.beforeAnswer = (path) async {
      if (path == me && first) {
        first = false;
        await late.future;
      }
    };
    final slow = dio.get<Object?>(me);
    await pumpEventQueue();
    await dio.get<Object?>(me);
    late.complete();
    expect((await slow).statusCode, 200);
    expect(server.count('200 POST $refresh'), 1);
  });

  test('the body is sent again and the new pair is saved', () async {
    final old = store.tokens!;
    expireAccessToken();
    final answer = await dio.put<Object?>(me, data: {'display_name': 'Ada'});
    expect(answer.json['display_name'], 'Ada');
    expect(server.log, ['401 PUT $me', '200 POST $refresh', '200 PUT $me']);
    expect(store.tokens!.refreshToken, isNot(old.refreshToken));

    // The saved pair is good for the next start of the app.
    expireAccessToken();
    await session.restore();
    expect((await dio.get<Object?>(me)).statusCode, 200);
  });

  test('a request is repeated once, not for ever', () async {
    server.overrides[me] = (401, '{}');
    await expectLater(dio.get<Object?>(me), failsWith(401));
    expect(server.log, ['401 GET $me', '200 POST $refresh', '401 GET $me']);
  });

  test('a rejected renewal ends the session once', () async {
    final seen = <SessionStatus>[];
    session.changes.listen(seen.add);
    server.api.revokeAll();
    await Future.wait([
      for (var i = 0; i < 3; i++)
        expectLater(dio.get<Object?>(me), failsWith(401)),
    ]);
    expect(seen, [SessionStatus.expired]);
    expect(server.count('401 POST $refresh'), 1);
    expect(store.tokens, isNull);
    expect(ended, 1);
    expect(session.access, isNull);
  });

  test('no connection during the renewal signs nobody out', () async {
    expireAccessToken();
    server.beforeAnswer = (path) async => server.offline = true;
    await expectLater(dio.get<Object?>(me), failsWith(null));
    expect(session.status, SessionStatus.signedIn);

    server
      ..beforeAnswer = null
      ..offline = false;
    expect((await dio.get<Object?>(me)).statusCode, 200);
  });

  test('signing out during a renewal is final', () async {
    expireAccessToken();
    final renewed = Completer<void>();
    server.beforeAnswer = (path) async {
      if (path == refresh) await renewed.future;
    };
    final request = expectLater(dio.get<Object?>(me), failsWith(401));
    await pumpEventQueue();
    await session.end();
    renewed.complete();
    await request;
    expect(session.status, SessionStatus.signedOut);
    expect(session.access, isNull);
    expect(store.tokens, isNull);
  });

  test('a slow write does not bring tokens back after signing out', () async {
    expireAccessToken();
    store.delays.add(const Duration(milliseconds: 50));
    final request = dio.get<Object?>(me).then<void>((_) {}, onError: (_) {});
    while (server.count('200 POST $refresh') == 0) {
      await pumpEventQueue(times: 1);
    }
    await pumpEventQueue();
    await session.end();
    await request;
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(store.tokens, isNull);
  });

  test('a request is never repeated as the next user', () async {
    expireAccessToken();
    final late = Completer<void>();
    server.beforeAnswer = (path) async {
      if (path == me) await late.future;
    };
    final rename = expectLater(
      dio.put<Object?>(me, data: {'display_name': 'Mallory'}),
      failsWith(401),
    );
    await pumpEventQueue();
    await session.end();
    await session.begin(await login('other@example.com', 'other password'));
    late.complete();
    await rename;
    server.beforeAnswer = null;
    expect((await dio.get<Object?>(me)).json['display_name'], 'Other');
  });

  test('the renewal of the last user is not in the way of the next', () async {
    expireAccessToken();
    final answers = [Completer<void>(), Completer<void>()];
    var renewals = 0;
    server.beforeAnswer = (path) async {
      if (path == refresh) await answers[renewals++].future;
    };
    final old = expectLater(dio.get<Object?>(me), failsWith(401));
    await pumpEventQueue();
    await session.end();
    await session.begin(await login('other@example.com', 'other password'));
    expireAccessToken();
    final first = dio.get<Object?>(me);
    await pumpEventQueue();
    expect(renewals, 2);

    // The old one ends while the new one is running. The next request has to
    // join the new one: a third would use its refresh token again.
    answers[0].complete();
    await old;
    final second = dio.get<Object?>(me);
    await pumpEventQueue();
    answers[1].complete();
    for (final mine in [first, second]) {
      expect((await mine).json['display_name'], 'Other');
    }
    expect(renewals, 2);
  });

  test('a renewal answered by a Wi-Fi login page ends the request', () async {
    expireAccessToken();
    server.overrides[refresh] = (200, '<html>Welcome to our Wi-Fi</html>');
    final answer = await guard(() => dio.get<Object?>(me))
        .timeout(const Duration(seconds: 1));
    expect((answer as Err).failure, Failure.unreadable);
    expect(session.status, SessionStatus.signedIn);

    server.overrides.clear();
    expect((await dio.get<Object?>(me)).statusCode, 200);
  });

  test('a store that fails once does not fail for ever', () async {
    expireAccessToken();
    store.failures = 1;
    final answer = await dio
        .get<Object?>(me)
        .timeout(const Duration(seconds: 1));
    expect(answer.statusCode, 200, reason: 'the new token is in memory');
    expect(store.tokens, isNot(isNull));

    await session.end();
    expect(store.tokens, isNull);
  });

  test('a store that cannot be read or deleted locks nobody in', () async {
    store.failures = 2;
    await expectLater(session.end(), throwsException);
    expect(session.status, SessionStatus.signedOut);
    expect(session.access, isNull);
    expect(ended, 1);

    await session.restore();
    expect(session.status, SessionStatus.signedOut);
  });

  test('the token goes to the api and to nobody else', () async {
    const picture = 'https://cdn.test$me';
    expireAccessToken();
    String? sent(Response<Object?>? answer) =>
        answer!.requestOptions.headers['Authorization'] as String?;
    expect(sent(await dio.get<Object?>(me)), startsWith('Bearer '));
    for (final other in [picture, 'https://api.test:8443$me']) {
      final failed = await dio
          .get<Object?>(other)
          .then<DioException?>(
            (_) => null,
            onError: (Object e) => e as DioException,
          );
      expect(sent(failed!.response), isNull, reason: other);
    }
    expect(server.count('200 POST $refresh'), 1);
  });

  test('without a session nothing is signed and nothing renewed', () async {
    await session.end();
    await expectLater(dio.get<Object?>(me), failsWith(401));
    expect(server.log, ['401 GET $me']);
  });

  group('SecureTokenStore', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    const secure = SecureTokenStore();

    test('gives back what it was given', () async {
      FlutterSecureStorage.setMockInitialValues({});
      expect(await secure.read(), isNull);
      await secure.write(store.tokens);
      expect((await secure.read())!.toJson(), store.tokens!.toJson());
      await secure.write(null);
      expect(await secure.read(), isNull);
    });

    test('treats what it cannot read as no session', () async {
      for (final broken in ['{', '{"accessToken": 1}', '[]', 'null']) {
        FlutterSecureStorage.setMockInitialValues({'session': broken});
        expect(await secure.read(), isNull, reason: broken);
      }
    });
  });
}
