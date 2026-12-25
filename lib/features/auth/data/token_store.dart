import 'dart:convert';

import 'package:flutter_clean_arch/features/auth/data/token_pair.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:json_annotation/json_annotation.dart';

abstract interface class TokenStore {
  Future<TokenPair?> read();

  /// Null deletes what is there.
  Future<void> write(TokenPair? tokens);
}

/// Keychain on iOS, a key from the Android Keystore on Android. The pair is
/// one entry, so it cannot be half written.
class SecureTokenStore implements TokenStore {
  const SecureTokenStore([this._storage = const FlutterSecureStorage()]);

  static const _key = 'session';
  final FlutterSecureStorage _storage;

  @override
  Future<TokenPair?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    try {
      return switch (jsonDecode(raw)) {
        final Map<String, Object?> json => TokenPair.fromJson(json),
        _ => null,
      };
    } on FormatException {
      return null;
    } on CheckedFromJsonException {
      return null;
    }
  }

  @override
  Future<void> write(TokenPair? tokens) => tokens == null
      ? _storage.delete(key: _key)
      : _storage.write(key: _key, value: jsonEncode(tokens));
}
