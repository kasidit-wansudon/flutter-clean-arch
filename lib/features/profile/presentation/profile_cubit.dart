import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_clean_arch/core/result.dart';
import 'package:flutter_clean_arch/features/profile/domain/profile.dart';

typedef ProfileState = ({Profile? profile, Failure? failure, bool busy});

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(this._profiles, this._rename)
    : super((profile: null, failure: null, busy: false));

  final ProfileRepository _profiles;
  final RenameProfile _rename;

  Future<void> load() => _run(_profiles.load);

  Future<bool> rename(String name) => _run(() => _rename(name));

  /// One request at a time; a failure leaves the profile that is shown alone.
  Future<bool> _run(Future<Result<Profile>> Function() request) async {
    if (state.busy) return false;
    emit((profile: state.profile, failure: null, busy: true));
    final result = await request();
    if (isClosed) return false;
    switch (result) {
      case Ok(:final value):
        emit((profile: value, failure: null, busy: false));
        return true;
      case Err(:final failure):
        emit((profile: state.profile, failure: failure, busy: false));
        return false;
    }
  }
}
