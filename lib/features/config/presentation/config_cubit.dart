import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_clean_arch/features/config/domain/app_config.dart';

class ConfigCubit extends Cubit<AppConfig> {
  ConfigCubit(this._configs) : super(const AppConfig());

  final ConfigRepository _configs;

  Future<void> load() async {
    final config = await _configs.load();
    if (!isClosed) emit(config);
  }
}

class MaintenanceBanner extends StatelessWidget {
  const MaintenanceBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final message = context.select(
      (ConfigCubit config) => config.state.maintenanceMessage,
    );
    if (message == null) return const SizedBox.shrink();
    return MaterialBanner(
      content: Text(message),
      leading: const Icon(Icons.build_circle_outlined),
      actions: const [SizedBox.shrink()],
    );
  }
}
