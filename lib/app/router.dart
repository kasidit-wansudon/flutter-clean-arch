import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_clean_arch/features/auth/domain/auth_repository.dart';
import 'package:flutter_clean_arch/features/auth/presentation/sign_in_cubit.dart';
import 'package:flutter_clean_arch/features/auth/presentation/sign_in_page.dart';
import 'package:flutter_clean_arch/features/config/presentation/config_cubit.dart';
import 'package:flutter_clean_arch/features/profile/presentation/edit_name_page.dart';
import 'package:flutter_clean_arch/features/profile/presentation/profile_cubit.dart';
import 'package:flutter_clean_arch/features/profile/presentation/profile_page.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

GoRouter createRouter(GetIt get, {String? initialLocation}) {
  final auth = get<AuthRepository>();
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: _Changes(auth.changes),
    redirect: (_, state) => guardRoute(auth.status, state.uri),
    routes: [
      GoRoute(
        path: '/starting',
        builder: (_, _) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      GoRoute(
        path: '/sign-in',
        builder: (_, _) => BlocProvider(
          create: (_) => get<SignInCubit>(),
          child: SignInPage(expired: auth.status == SessionStatus.expired),
        ),
      ),
      // Everything in the shell shares one ProfileCubit. It goes away with the
      // shell when the user signs out.
      ShellRoute(
        builder: (_, _, child) => MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => get<ProfileCubit>()..load()),
            BlocProvider(create: (_) => get<ConfigCubit>()..load()),
          ],
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => ProfilePage(
              banner: const MaintenanceBanner(),
              onSignOut: auth.signOut,
              onEdit: context.watch<ConfigCubit>().state.profileEditing
                  ? () => context.go('/name')
                  : null,
            ),
            routes: [
              GoRoute(
                path: 'name',
                builder: (context, _) =>
                    EditNamePage(onSaved: () => context.go('/')),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

/// Where to go instead of [uri], or null to go there. The page the user wanted
/// travels along as `from` and is opened after signing in.
String? guardRoute(SessionStatus status, Uri uri) {
  const outside = {'/starting', '/sign-in'};
  final isOutside = outside.contains(uri.path);
  final wanted = isOutside ? _safe(uri.queryParameters['from']) : '$uri';

  String at(String path) {
    if (uri.path == path) return '$uri';
    return Uri(
      path: path,
      queryParameters: wanted == '/' ? null : {'from': wanted},
    ).toString();
  }

  final target = switch (status) {
    SessionStatus.unknown => at('/starting'),
    SessionStatus.signedOut || SessionStatus.expired => at('/sign-in'),
    SessionStatus.signedIn => wanted,
  };
  return target == '$uri' ? null : target;
}

/// `from` is part of a link and so can be written by anybody. Only a page of
/// this app is accepted, and not one that would lead back here.
String _safe(String? from) {
  final uri = from == null ? null : Uri.tryParse(from);
  final ours =
      uri != null &&
      !uri.hasScheme &&
      !uri.hasAuthority &&
      uri.path.startsWith('/') &&
      uri.path != '/starting' &&
      uri.path != '/sign-in';
  return ours ? from! : '/';
}

class _Changes extends ChangeNotifier {
  _Changes(Stream<Object?> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
