// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'config_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ConfigDto _$ConfigDtoFromJson(Map<String, dynamic> json) => $checkedCreate(
  'ConfigDto',
  json,
  ($checkedConvert) {
    final val = ConfigDto(
      profileEditing: $checkedConvert(
        'profile_editing',
        (v) => v as bool? ?? true,
      ),
      maintenanceMessage: $checkedConvert(
        'maintenance_message',
        (v) => v as String?,
      ),
    );
    return val;
  },
  fieldKeyMap: const {
    'profileEditing': 'profile_editing',
    'maintenanceMessage': 'maintenance_message',
  },
);

Map<String, dynamic> _$ConfigDtoToJson(ConfigDto instance) => <String, dynamic>{
  'profile_editing': instance.profileEditing,
  'maintenance_message': instance.maintenanceMessage,
};
