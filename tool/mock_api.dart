/// A server for development and tests. It keeps everything in memory:
///
///     dart run tool/mock_api.dart --port 8080 --access-seconds 15
///
/// Sign in as demo@example.com with the password "demo password".
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

typedef Reply = ({int status, Map<String, Object?> body});

class MockApi {
  MockApi({
    this.accessLifetime = const Duration(seconds: 15),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final Duration accessLifetime;
  final DateTime Function() _now;

  final config = <String, Object?>{
    'profile_editing': true,
    'maintenance_message': null,
  };
  final _users = [
    _User(1, 'demo@example.com', 'demo password', 'Demo'),
    _User(2, 'other@example.com', 'other password', 'Other'),
  ];
  final _access = <String, ({_Login login, DateTime until})>{};
  final _refresh = <String, ({_Login login, bool used})>{};
  int _serial = 0;
  final _random = Random.secure();

  /// Ends every session, as an administrator could.
  void revokeAll() => [
    for (final entry in _refresh.values) entry.login.revoked = true,
  ];

  Reply handle(String method, String path, {String? bearer, Object? body}) =>
      switch (('$method $path', body)) {
        (
          'POST /api/v1/auth/login',
          {'email': final String email, 'password': final String password},
        ) =>
          _login(email, password),
        ('POST /api/v1/auth/refresh', {'refresh_token': final String token}) =>
          _rotate(token),
        ('GET /api/v1/users/me', _) => _me(bearer, (user) => user),
        ('PUT /api/v1/users/me', {'display_name': final String name})
            when name.trim().isNotEmpty && name.runes.length <= 80 =>
          _me(bearer, (user) => user..displayName = name),
        ('PUT /api/v1/users/me', _) => _error(422, 'display_name'),
        ('GET /api/v1/config', _) => (status: 200, body: {...config}),
        _ => _error(404, 'not found'),
      };

  Reply _login(String email, String password) {
    for (final user in _users) {
      if (user.email == email && user.password == password) {
        return _tokens(_Login(user));
      }
    }
    return _error(401, 'wrong email or password');
  }

  /// A refresh token works once. When it comes back a second time somebody has
  /// a copy, and nobody can tell who: the whole login ends.
  Reply _rotate(String token) {
    final known = _refresh[token];
    if (known == null || known.login.revoked) return _error(401, 'refresh');
    if (known.used) {
      known.login.revoked = true;
      return _error(401, 'refresh token used twice');
    }
    _refresh[token] = (login: known.login, used: true);
    return _tokens(known.login);
  }

  Reply _tokens(_Login login) {
    final access = _token('access');
    final refresh = _token('refresh');
    _access[access] = (login: login, until: _now().add(accessLifetime));
    _refresh[refresh] = (login: login, used: false);
    return (
      status: 200,
      body: {'access_token': access, 'refresh_token': refresh},
    );
  }

  Reply _me(String? bearer, _User Function(_User user) action) {
    final access = _access[bearer];
    if (access == null ||
        access.login.revoked ||
        !_now().isBefore(access.until)) {
      return _error(401, 'access token');
    }
    final user = action(access.login.user);
    return (
      status: 200,
      body: {
        'id': user.id,
        'email': user.email,
        'display_name': user.displayName,
      },
    );
  }

  String _token(String kind) =>
      '$kind-${++_serial}-${_random.nextInt(1 << 32).toRadixString(16)}';

  Reply _error(int status, String message) =>
      (status: status, body: {'error': message});
}

class _User {
  _User(this.id, this.email, this.password, this.displayName);
  final int id;
  final String email;
  final String password;
  String displayName;
}

class _Login {
  _Login(this.user);
  final _User user;
  bool revoked = false;
}

Future<void> main(List<String> arguments) async {
  int option(String name, int fallback) {
    final at = arguments.indexOf('--$name');
    return at < 0 ? fallback : int.parse(arguments[at + 1]);
  }

  final api = MockApi(
    accessLifetime: Duration(seconds: option('access-seconds', 15)),
  );
  final server = await HttpServer.bind(
    InternetAddress.loopbackIPv4,
    option('port', 8080),
  );
  stdout.writeln('http://localhost:${server.port}');
  // Not one after the other: a client that stalls must not stop the rest.
  server.listen((request) => _serve(api, request));
}

Future<void> _serve(MockApi api, HttpRequest request) async {
  final response = request.response;
  // `flutter run -d chrome` serves the app from another port.
  response.headers
    ..set('access-control-allow-origin', '*')
    ..set('access-control-allow-headers', 'authorization, content-type')
    ..set('access-control-allow-methods', 'GET, POST, PUT');
  if (request.method == 'OPTIONS') {
    response.statusCode = 204;
    return response.close();
  }
  final path = request.uri.path;
  Reply reply;
  try {
    final text = await utf8.decodeStream(request);
    reply = api.handle(
      request.method,
      path,
      bearer: request.headers.value('authorization')?.split(' ').last,
      body: text.isEmpty ? null : jsonDecode(text),
    );
  } on Exception catch (e) {
    // Not JSON, or a client that left halfway.
    reply = (status: 400, body: {'error': '$e'});
  }
  stdout.writeln('${reply.status} ${request.method} $path');
  response
    ..statusCode = reply.status
    ..headers.contentType = ContentType.json
    ..write(jsonEncode(reply.body));
  await response.close();
}
