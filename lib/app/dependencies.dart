import 'package:flutter_clean_arch/core/network.dart';
import 'package:flutter_clean_arch/core/ttl_cache.dart';
import 'package:flutter_clean_arch/features/auth/data/auth_interceptor.dart';
import 'package:flutter_clean_arch/features/auth/data/auth_repository_impl.dart';
import 'package:flutter_clean_arch/features/auth/data/session.dart';
import 'package:flutter_clean_arch/features/auth/data/token_store.dart';
import 'package:flutter_clean_arch/features/auth/domain/auth_repository.dart';
import 'package:flutter_clean_arch/features/auth/domain/sign_in.dart';
import 'package:flutter_clean_arch/features/auth/presentation/sign_in_cubit.dart';
import 'package:flutter_clean_arch/features/config/data/config_repository_impl.dart';
import 'package:flutter_clean_arch/features/config/domain/app_config.dart';
import 'package:flutter_clean_arch/features/config/presentation/config_cubit.dart';
import 'package:flutter_clean_arch/features/profile/data/profile_repository_impl.dart';
import 'package:flutter_clean_arch/features/profile/domain/profile.dart';
import 'package:flutter_clean_arch/features/profile/presentation/profile_cubit.dart';
import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce/hive_ce.dart';

/// Puts the app together. This folder is the only one that knows all layers;
/// everything else gets what it needs through its constructor and never asks
/// GetIt for it.
///
/// What touches the outside world comes in as an argument, so a test can run
/// the real app on a fake server, store and clock.
void registerDependencies(
  GetIt get, {
  required Uri apiUrl,
  required TokenStore tokenStore,
  required Box<String> userBox,
  required Box<String> appBox,
  HttpClientAdapter? http,
  Clock? now,
}) {
  Dio dio() {
    final dio = createDio(apiUrl);
    if (http != null) dio.httpClientAdapter = http;
    return dio;
  }

  // Emptied when the user leaves. What is the same for everybody has its own.
  final userCache = TtlCache(userBox, now: now);
  final appCache = TtlCache(appBox, now: now);

  final public = dio();
  final authApi = AuthApi(public);
  final session = Session(
    tokenStore,
    refresh: authApi.refresh,
    onEnd: userCache.clear,
  );
  final private = dio();
  private.interceptors.add(AuthInterceptor(private, session));

  get
    ..registerSingleton<AuthRepository>(AuthRepositoryImpl(authApi, session))
    ..registerSingleton<ProfileRepository>(
      ProfileRepositoryImpl(private, userCache),
    )
    ..registerSingleton<ConfigRepository>(
      ConfigRepositoryImpl(public, appCache),
    )
    ..registerFactory(() => SignInCubit(SignIn(get())))
    ..registerFactory(() => ProfileCubit(get(), RenameProfile(get())))
    ..registerFactory(() => ConfigCubit(get()));
}
