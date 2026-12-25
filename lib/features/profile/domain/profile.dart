import 'package:equatable/equatable.dart';
import 'package:flutter_clean_arch/core/result.dart';

class Profile extends Equatable {
  const Profile({required this.email, required this.displayName, this.savedAt});

  final String email;
  final String displayName;

  /// Set when this is a copy from an earlier visit because the server could
  /// not be reached.
  final DateTime? savedAt;

  @override
  List<Object?> get props => [email, displayName, savedAt];
}

abstract interface class ProfileRepository {
  Future<Result<Profile>> load();
  Future<Result<Profile>> rename(String displayName);
}

class RenameProfile {
  const RenameProfile(this._profiles);

  static const maxLength = 80;
  final ProfileRepository _profiles;

  Future<Result<Profile>> call(String input) async {
    final name = input.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty || name.runes.length > maxLength) {
      return const Err(Failure.invalidName);
    }
    return _profiles.rename(name);
  }
}
