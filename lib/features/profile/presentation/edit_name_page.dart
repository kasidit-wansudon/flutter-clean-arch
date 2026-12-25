import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_clean_arch/core/failure_text.dart';
import 'package:flutter_clean_arch/features/profile/presentation/profile_cubit.dart';
import 'package:flutter_clean_arch/l10n/app_localizations.dart';

class EditNamePage extends StatefulWidget {
  const EditNamePage({super.key, required this.onSaved});

  final VoidCallback onSaved;

  @override
  State<EditNamePage> createState() => _EditNamePageState();
}

class _EditNamePageState extends State<EditNamePage> {
  /// Empty when a link led straight here and the profile is still loading.
  late final _name = TextEditingController(
    text: context.read<ProfileCubit>().state.profile?.displayName,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final saved = await context.read<ProfileCubit>().rename(_name.text);
    if (saved && mounted) widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (profile: _, :failure, :busy) = context.watch<ProfileCubit>().state;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.editName)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          spacing: 16,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const Key('name'),
              controller: _name,
              autofocus: true,
              decoration: InputDecoration(
                labelText: l10n.displayName,
                errorText: failure == null ? null : l10n.failure(failure),
              ),
            ),
            FilledButton(
              key: const Key('save'),
              onPressed: busy ? null : _save,
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }
}
