import 'dart:convert';

import 'package:hive_ce/hive_ce.dart';
import 'package:json_annotation/json_annotation.dart';

typedef Clock = DateTime Function();

/// JSON objects that expire, kept in a Hive box.
///
/// An expired entry is still handed out, marked as not fresh: without a
/// connection, old data that says how old it is beats an error page.
class TtlCache {
  TtlCache(this._box, {Clock? now}) : _now = now ?? DateTime.now;

  final Box<String> _box;
  final Clock _now;
  int _generation = 0;

  /// Ask for a ticket *before* the request whose answer will be stored. When
  /// the cache is cleared in between, the answer belongs to the user who just
  /// left, and [put] drops it.
  CacheTicket ticket() => CacheTicket._(_generation);

  /// A full disk is no error: what could not be saved can still be shown.
  Future<void> put(
    CacheTicket ticket,
    String key,
    Map<String, Object?> data, {
    required Duration ttl,
  }) async {
    if (ticket._generation != _generation) return;
    final saved = _now();
    final entry = jsonEncode({
      'saved': saved.millisecondsSinceEpoch,
      'until': saved.add(ttl).millisecondsSinceEpoch,
      'data': data,
    });
    try {
      await _box.put(key, entry);
    } on Exception {
      // The next answer tries again.
    }
  }

  /// Null when there is nothing, or nothing that this version of the app can
  /// [read]: after an update the entry can be from the one before.
  CacheEntry<T>? get<T>(String key, T Function(Map<String, Object?>) read) {
    final raw = _box.get(key);
    if (raw == null) return null;
    try {
      if (jsonDecode(raw) case {
        'saved': final int saved,
        'until': final int until,
        'data': final Map<String, Object?> data,
      }) {
        final now = _now().millisecondsSinceEpoch;
        return CacheEntry(
          data: read(data),
          savedAt: DateTime.fromMillisecondsSinceEpoch(saved),
          // Saved in the future means that the clock was changed; an entry
          // must not live on for years because of that.
          isFresh: saved <= now && now < until,
        );
      }
    } on FormatException {
      // Falls through: unreadable is the same as absent.
    } on CheckedFromJsonException {
      // The same.
    }
    return null;
  }

  Future<void> clear() async {
    _generation++;
    await _box.clear();
  }
}

class CacheTicket {
  const CacheTicket._(this._generation);
  final int _generation;
}

class CacheEntry<T> {
  const CacheEntry({
    required this.data,
    required this.savedAt,
    required this.isFresh,
  });

  final T data;
  final DateTime savedAt;
  final bool isFresh;
}
