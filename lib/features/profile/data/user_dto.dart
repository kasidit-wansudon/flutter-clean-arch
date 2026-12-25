import 'package:flutter_clean_arch/features/profile/domain/profile.dart';
import 'package:json_annotation/json_annotation.dart';

part 'user_dto.g.dart';

@JsonSerializable()
class UserDto {
  const UserDto({
    required this.id,
    required this.email,
    required this.displayName,
  });

  factory UserDto.fromJson(Map<String, Object?> json) =>
      _$UserDtoFromJson(json);

  final int id;
  final String email;
  final String displayName;

  Map<String, Object?> toJson() => _$UserDtoToJson(this);

  Profile toDomain({DateTime? savedAt}) =>
      Profile(email: email, displayName: displayName, savedAt: savedAt);
}
