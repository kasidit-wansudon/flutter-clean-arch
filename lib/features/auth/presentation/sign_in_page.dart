import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_clean_arch/core/failure_text.dart';
import 'package:flutter_clean_arch/core/result.dart';
import 'package:flutter_clean_arch/features/auth/presentation/sign_in_cubit.dart';
import 'package:flutter_clean_arch/l10n/app_localizations.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({super.key, this.expired = false});

  /// Whether to explain why the user is suddenly here.
  final bool expired;

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() =>
      context.read<SignInCubit>().submit(_email.text, _password.text);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (:busy, :failure) = context.watch<SignInCubit>().state;
    final aboutEmail = failure == Failure.invalidEmail;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.signIn)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: AutofillGroup(
              child: Column(
                spacing: 16,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.expired) Text(l10n.sessionExpired),
                  TextField(
                    key: const Key('email'),
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.username],
                    decoration: InputDecoration(
                      labelText: l10n.email,
                      errorText: aboutEmail ? l10n.failure(failure!) : null,
                    ),
                  ),
                  TextField(
                    key: const Key('password'),
                    controller: _password,
                    obscureText: true,
                    autofillHints: const [AutofillHints.password],
                    decoration: InputDecoration(
                      labelText: l10n.password,
                      errorText: failure == null || aboutEmail
                          ? null
                          : l10n.failure(failure),
                    ),
                    onSubmitted: (_) => _submit(),
                  ),
                  FilledButton(
                    key: const Key('sign-in'),
                    onPressed: busy ? null : _submit,
                    child: Text(l10n.signIn),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
