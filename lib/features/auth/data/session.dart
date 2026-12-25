import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_clean_arch/features/auth/data/token_pair.dart';
import 'package:flutter_clean_arch/features/auth/data/token_store.dart';
import 'package:flutter_clean_arch/features/auth/domain/auth_repository.dart';

/// An access token, and which login it came from.
typedef Access = ({int login, String token});

/// Owns the tokens.
///
/// The server takes every refresh token once. Two renewals side by side would
/// therefore look like a stolen token and end the session, so there is never
/// more than one, and everybody who needs a new token waits for it.
class Session {
  Session(this._store, {required this._refresh, required this._onEnd});

  final TokenStore _store;
  final Future<TokenPair> Function(String refreshToken) _refresh;

  /// Removes what belongs to the user who leaves.
  final Future<void> Function() _onEnd;

  final _changes = StreamController<SessionStatus>.broadcast();
  SessionStatus _status = SessionStatus.unknown;
  TokenPair? _tokens;

  /// Counts sign-ins and sign-outs. Whatever began under another number
  /// belongs to somebody who is gone.
  int _login = 0;
  Future<void>? _renewal;
  Future<void> _written = Future.value();

  SessionStatus get status => _status;
  Stream<SessionStatus> get changes => _changes.stream;
  Access? get access => switch (_tokens) {
    null => null,
    final tokens => (login: _login, token: tokens.accessToken),
  };

  /// A key store can lose its key, for example when a phone is restored from a
  /// backup. That is a reason to sign in again, not to be stuck at the start.
  ///
  /// Without a session nothing of the last user may stay either. It can still
  /// be there after such a loss, or when the app was closed while signing out.
  Future<void> restore() async {
    TokenPair? saved;
    try {
      saved = await _store.read();
    } on Exception {
      // The same as no session.
    }
    _switchTo(saved);
    try {
      if (saved == null) await _onEnd();
    } finally {
      _become(saved == null ? SessionStatus.signedOut : SessionStatus.signedIn);
    }
  }

  Future<void> begin(TokenPair tokens) async {
    _switchTo(tokens);
    await _save(tokens);
    _become(SessionStatus.signedIn);
  }

  /// The user is out in any case. An error afterwards means that something of
  /// the session is still on the device.
  Future<void> end({bool expired = false}) async {
    _switchTo(null);
    try {
      await Future.wait([_write(null), _onEnd()]);
    } finally {
      _become(expired ? SessionStatus.expired : SessionStatus.signedOut);
    }
  }

  /// Whether a request that was [rejected] may be sent again. False when its
  /// login is over, even if somebody else has signed in meanwhile: the request
  /// must not be repeated in their name.
  ///
  /// Throws what the renewal throws when the server cannot be asked: being
  /// offline is no reason to sign anybody out.
  Future<bool> renew(Access rejected) async {
    // Otherwise it was rejected late, and somebody else has renewed it.
    if (rejected.token == _tokens?.accessToken) {
      await (_renewal ??= _renew(_tokens!));
    }
    return rejected.login == _login;
  }

  Future<void> _renew(TokenPair old) async {
    final login = _login;
    try {
      final fresh = await _refresh(old.refreshToken);
      // Signed out while waiting; the answer must not bring the session back.
      if (login != _login) return;
      _tokens = fresh;
      await _save(fresh);
    } on DioException catch (e) {
      if (e.response?.statusCode != 401) rethrow;
      if (login == _login) await end(expired: true);
    } finally {
      if (login == _login) _renewal = null;
    }
  }

  void _switchTo(TokenPair? tokens) {
    _login++;
    _renewal = null;
    _tokens = tokens;
  }

  /// Without a working store the session still lasts until the app is closed.
  Future<void> _save(TokenPair tokens) async {
    try {
      await _write(tokens);
    } on Exception {
      // Nothing to do: the next renewal tries again.
    }
  }

  /// One write after the other, so that the last one asked for is the one that
  /// stays, also on a slow device. A failed one does not stop the next.
  Future<void> _write(TokenPair? tokens) {
    final writing = _written.then((_) => _store.write(tokens));
    _written = writing.then<void>((_) {}, onError: (_) {});
    return writing;
  }

  void _become(SessionStatus status) {
    _status = status;
    _changes.add(status);
  }
}
