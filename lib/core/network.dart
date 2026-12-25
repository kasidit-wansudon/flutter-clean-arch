import 'package:dio/dio.dart';
import 'package:flutter_clean_arch/core/result.dart';
import 'package:json_annotation/json_annotation.dart';

Dio createDio(Uri apiUrl) => Dio(
  BaseOptions(
    baseUrl: apiUrl.toString(),
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 20),
  ),
);

/// Reads the server address. Passwords and tokens go there, so plain http is
/// only accepted for a server on the developer's own machine (10.0.2.2 is that
/// machine as an Android emulator sees it).
Uri parseApiUrl(String input) {
  const ownMachine = {'localhost', '127.0.0.1', '10.0.2.2'};
  final url = Uri.tryParse(input);
  final usable =
      url != null &&
      url.host.isNotEmpty &&
      (url.isScheme('https') ||
          url.isScheme('http') && ownMachine.contains(url.host));
  if (!usable) {
    throw ArgumentError.value(input, 'API_URL', 'must be an https address');
  }
  return url;
}

/// The one place where exceptions of the network turn into a [Failure].
/// Everything else is a bug and is left to crash.
Future<Result<T>> guard<T>(Future<T> Function() request) async {
  try {
    return Ok(await request());
  } on DioException catch (e) {
    return Err(switch (e.response?.statusCode) {
      null when _isUnreadable(e.error) => Failure.unreadable,
      null => Failure.offline,
      401 => Failure.sessionOver,
      _ => Failure.server,
    });
  } on Exception catch (e) {
    if (_isUnreadable(e)) return const Err(Failure.unreadable);
    rethrow;
  }
}

bool _isUnreadable(Object? error) =>
    error is FormatException ||
    error is CheckedFromJsonException ||
    error is NotJsonObject;

class NotJsonObject implements Exception {}

extension JsonBody on Response<Object?> {
  /// The body as a JSON object. A captive portal, for example, answers 200
  /// with a page of HTML.
  Map<String, Object?> get json => switch (data) {
    final Map<String, Object?> body => body,
    _ => throw NotJsonObject(),
  };
}
