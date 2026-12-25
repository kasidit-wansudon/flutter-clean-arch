import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_clean_arch/core/failure_text.dart';
import 'package:flutter_clean_arch/features/profile/presentation/profile_cubit.dart';
import 'package:flutter_clean_arch/l10n/app_localizations.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.banner,
    required this.onSignOut,
    required this.onEdit,
  });

  /// Comes from another feature, so it is handed in from outside.
  final Widget banner;
  final VoidCallback onSignOut;

  /// Null when the name cannot be changed at the moment.
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (:profile, :failure, :busy) = context.watch<ProfileCubit>().state;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.profile),
        actions: [
          TextButton(
            key: const Key('sign-out'),
            onPressed: onSignOut,
            child: Text(l10n.signOut),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          banner,
          if (busy) const LinearProgressIndicator(),
          if (profile?.savedAt case final savedAt?)
            ListTile(
              leading: const Icon(Icons.cloud_off),
              title: Text(l10n.savedCopy(savedAt)),
            ),
          if (profile != null) ...[
            ListTile(
              title: Text(profile.displayName),
              subtitle: Text(l10n.displayName),
              trailing: IconButton(
                tooltip: l10n.editName,
                onPressed: onEdit,
                icon: const Icon(Icons.edit),
              ),
            ),
            ListTile(title: Text(profile.email), subtitle: Text(l10n.email)),
          ],
          if (failure != null)
            ListTile(
              leading: const Icon(Icons.error_outline),
              title: Text(l10n.failure(failure)),
            ),
          if (failure != null || profile?.savedAt != null)
            Center(
              child: OutlinedButton(
                onPressed: busy ? null : context.read<ProfileCubit>().load,
                child: Text(l10n.retry),
              ),
            ),
        ],
      ),
    );
  }
}
