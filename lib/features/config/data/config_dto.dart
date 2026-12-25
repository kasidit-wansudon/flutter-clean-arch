import 'package:flutter_clean_arch/features/config/domain/app_config.dart';
import 'package:json_annotation/json_annotation.dart';

part 'config_dto.g.dart';

@JsonSerializable()
class ConfigDto {
  const ConfigDto({this.profileEditing = true, this.maintenanceMessage});

  factory ConfigDto.fromJson(Map<String, Object?> json) =>
      _$ConfigDtoFromJson(json);

  final bool profileEditing;
  final String? maintenanceMessage;

  Map<String, Object?> toJson() => _$ConfigDtoToJson(this);

  AppConfig toDomain() => AppConfig(
    profileEditing: profileEditing,
    maintenanceMessage: maintenanceMessage,
  );
}
