import 'package:dio/dio.dart';
import 'package:flutter_clean_arch/core/network.dart';
import 'package:flutter_clean_arch/core/result.dart';
import 'package:flutter_clean_arch/core/ttl_cache.dart';
import 'package:flutter_clean_arch/features/profile/data/user_dto.dart';
import 'package:flutter_clean_arch/features/profile/domain/profile.dart';

/// Server first. The cache is only for the moments without one.
class ProfileRepositoryImpl implements ProfileRepository {
  const ProfileRepositoryImpl(this._dio, this._cache);

  static const _path = '/api/v1/users/me';
  static const _key = 'profile';

  final Dio _dio;
  final TtlCache _cache;

  @override
  Future<Result<Profile>> load() async {
    final result = await _request(() => _dio.get<Object?>(_path));
    // Also when a Wi-Fi login page answers in place of the server. Only who is
    // no longer signed in must not see the copy.
    return switch (result) {
      Ok() || Err(failure: Failure.sessionOver) => result,
      Err() => _saved() ?? result,
    };
  }

  @override
  Future<Result<Profile>> rename(String displayName) => _request(
    () => _dio.put<Object?>(_path, data: {'display_name': displayName}),
  );

  Future<Result<Profile>> _request(Future<Response<Object?>> Function() send) {
    final ticket = _cache.ticket();
    return guard(() async {
      final user = UserDto.fromJson((await send()).json);
      await _cache.put(
        ticket,
        _key,
        user.toJson(),
        ttl: const Duration(days: 7),
      );
      return user.toDomain();
    });
  }

  /// After a week without a connection the copy says too little to be shown.
  Result<Profile>? _saved() {
    final entry = _cache.get(_key, UserDto.fromJson);
    if (entry == null || !entry.isFresh) return null;
    return Ok(entry.data.toDomain(savedAt: entry.savedAt));
  }
}
