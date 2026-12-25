import 'package:dio/dio.dart';
import 'package:flutter_clean_arch/core/network.dart';
import 'package:flutter_clean_arch/core/result.dart';
import 'package:flutter_clean_arch/features/auth/data/session.dart';
import 'package:flutter_clean_arch/features/auth/data/token_pair.dart';
import 'package:flutter_clean_arch/features/auth/domain/auth_repository.dart';

/// Uses a [Dio] without [AuthInterceptor]: a wrong password is a 401 too, and
/// must not start a renewal.
class AuthApi {
  const AuthApi(this._dio);

  final Dio _dio;

  Future<TokenPair> login(String email, String password) =>
      _post('/api/v1/auth/login', {'email': email, 'password': password});

  Future<TokenPair> refresh(String refreshToken) =>
      _post('/api/v1/auth/refresh', {'refresh_token': refreshToken});

  Future<TokenPair> _post(String path, Map<String, String> body) async =>
      TokenPair.fromJson((await _dio.post<Object?>(path, data: body)).json);
}

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._api, this._session);

  final AuthApi _api;
  final Session _session;

  @override
  SessionStatus get status => _session.status;

  @override
  Stream<SessionStatus> get changes => _session.changes;

  @override
  Future<void> restore() => _session.restore();

  @override
  Future<Result<void>> signIn(String email, String password) async {
    final result = await guard(() => _api.login(email, password));
    switch (result) {
      case Ok(value: final tokens):
        await _session.begin(tokens);
        return const Ok(null);
      case Err(failure: Failure.sessionOver):
        return const Err(Failure.wrongCredentials);
      case Err(:final failure):
        return Err(failure);
    }
  }

  @override
  Future<void> signOut() => _session.end();
}
