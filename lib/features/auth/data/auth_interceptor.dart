import 'package:dio/dio.dart';
import 'package:flutter_clean_arch/features/auth/data/session.dart';

/// Signs requests with the access token. When the server rejects it, gets a
/// new one and sends the request again, once.
///
/// Whatever else goes wrong during the renewal, Dio wraps in a [DioException].
///
/// The body is sent a second time from memory, so this is for JSON. An upload
/// from a stream cannot be repeated and needs a token that is fresh to begin
/// with.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._dio, this._session);

  static const _access = 'auth.access';
  static const _repeated = 'auth.repeated';

  final Dio _dio;
  final Session _session;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final access = _session.access;
    options.extra[_access] = access;
    if (access != null) {
      options.headers['Authorization'] = 'Bearer ${access.token}';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final used = options.extra[_access] as Access?;
    if (err.response?.statusCode != 401 ||
        used == null ||
        options.extra[_repeated] == true) {
      return handler.next(err);
    }
    try {
      if (!await _session.renew(used)) return handler.next(err);
      options.extra[_repeated] = true;
      handler.resolve(await _dio.fetch<Object?>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
