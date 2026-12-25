import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_clean_arch/features/auth/data/token_pair.dart';
import 'package:flutter_clean_arch/features/auth/data/token_store.dart';
import 'package:hive_ce/hive_ce.dart';

import '../tool/mock_api.dart';

/// Connects Dio to [MockApi] without a socket. Everything above the socket is
/// the real thing.
class MockTransport implements HttpClientAdapter {
  MockTransport(this.api);

  final MockApi api;
  bool offline = false;

  /// Requests as `200 GET /path`, in the order they were answered.
  final log = <String>[];

  /// Runs when the server has answered and before the app hears of it.
  Future<void> Function(String path)? beforeAnswer;

  /// Answers instead of the api, with a raw body.
  final overrides = <String, (int, String)>{};

  int count(String line) => log.where((l) => l == line).length;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;
    if (offline) throw const SocketException('offline');
    final bytes = <int>[
      if (requestStream != null)
        await for (final part in requestStream) ...part,
    ];
    final authorization = options.headers['Authorization'] as String?;
    final int status;
    final String body;
    if (overrides[path] case (final s, final b)) {
      (status, body) = (s, b);
    } else {
      final reply = api.handle(
        options.method,
        path,
        bearer: authorization?.substring('Bearer '.length),
        body: bytes.isEmpty ? null : jsonDecode(utf8.decode(bytes)),
      );
      (status, body) = (reply.status, jsonEncode(reply.body));
    }
    log.add('$status ${options.method} $path');
    await beforeAnswer?.call(path);
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        'content-type': [
          body.startsWith('<') ? 'text/html' : 'application/json',
        ],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this.tokens]);

  TokenPair? tokens;

  /// How long the next writes take, first one first.
  final delays = <Duration>[];

  /// How many of the next calls fail, like a key store that lost its key.
  int failures = 0;

  void _failMaybe() {
    if (failures > 0) {
      failures--;
      throw PlatformException(code: 'key store');
    }
  }

  @override
  Future<TokenPair?> read() async {
    _failMaybe();
    return tokens;
  }

  @override
  Future<void> write(TokenPair? tokens) async {
    _failMaybe();
    if (delays.isNotEmpty) await Future<void>.delayed(delays.removeAt(0));
    this.tokens = tokens;
  }
}

/// A clock that only moves when told to.
class TestClock {
  DateTime time = DateTime(2030, 1, 1, 12);
  DateTime now() => time;
  void advance(Duration by) => time = time.add(by);
}

int _boxes = 0;

/// A box that lives in memory; Hive writes nothing to the disk for it.
Future<Box<String>> memoryBox() =>
    Hive.openBox('test${_boxes++}', bytes: Uint8List(0));
