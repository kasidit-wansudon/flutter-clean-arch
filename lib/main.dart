import 'package:flutter/material.dart';
import 'package:flutter_clean_arch/app/app.dart';
import 'package:flutter_clean_arch/app/dependencies.dart';
import 'package:flutter_clean_arch/core/network.dart';
import 'package:flutter_clean_arch/features/auth/data/token_store.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

const _apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://localhost:8080',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  registerDependencies(
    GetIt.instance,
    apiUrl: parseApiUrl(_apiUrl),
    tokenStore: const SecureTokenStore(),
    userBox: await Hive.openBox('user_cache'),
    appBox: await Hive.openBox('app_cache'),
  );
  runApp(App(get: GetIt.instance));
}
