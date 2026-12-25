import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_clean_arch/app/router.dart';
import 'package:flutter_clean_arch/features/auth/domain/auth_repository.dart';
import 'package:flutter_clean_arch/l10n/app_localizations.dart';
import 'package:get_it/get_it.dart';

class App extends StatefulWidget {
  const App({super.key, required this.get, this.initialLocation});

  final GetIt get;
  final String? initialLocation;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final _router = createRouter(
    widget.get,
    initialLocation: widget.initialLocation,
  );

  @override
  void initState() {
    super.initState();
    unawaited(widget.get<AuthRepository>().restore());
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: ThemeData(colorSchemeSeed: Colors.indigo),
    darkTheme: ThemeData(
      colorSchemeSeed: Colors.indigo,
      brightness: Brightness.dark,
    ),
    routerConfig: _router,
  );
}
