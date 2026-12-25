import 'package:dio/dio.dart';
import 'package:flutter_clean_arch/core/network.dart';
import 'package:flutter_clean_arch/core/result.dart';
import 'package:flutter_clean_arch/core/ttl_cache.dart';
import 'package:flutter_clean_arch/features/config/data/config_dto.dart';
import 'package:flutter_clean_arch/features/config/domain/app_config.dart';

/// Cache first: the server is asked again when the copy is too old.
class ConfigRepositoryImpl implements ConfigRepository {
  const ConfigRepositoryImpl(this._dio, this._cache);

  static const _key = 'config';

  final Dio _dio;
  final TtlCache _cache;

  @override
  Future<AppConfig> load() async {
    final saved = _cache.get(_key, ConfigDto.fromJson);
    if (saved != null && saved.isFresh) return saved.data.toDomain();
    final ticket = _cache.ticket();
    final result = await guard(() async {
      final response = await _dio.get<Object?>('/api/v1/config');
      return ConfigDto.fromJson(response.json);
    });
    switch (result) {
      case Ok(value: final config):
        await _cache.put(
          ticket,
          _key,
          config.toJson(),
          ttl: const Duration(minutes: 10),
        );
        return config.toDomain();
      case Err():
        return saved?.data.toDomain() ?? const AppConfig();
    }
  }
}
