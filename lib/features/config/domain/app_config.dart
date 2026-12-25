import 'package:equatable/equatable.dart';

/// What the server can switch without a new release. The defaults are what a
/// first start without a connection gets.
class AppConfig extends Equatable {
  const AppConfig({this.profileEditing = true, this.maintenanceMessage});

  final bool profileEditing;
  final String? maintenanceMessage;

  @override
  List<Object?> get props => [profileEditing, maintenanceMessage];
}

abstract interface class ConfigRepository {
  /// Always answers: with the server's config, the last known one, or the
  /// defaults.
  Future<AppConfig> load();
}
