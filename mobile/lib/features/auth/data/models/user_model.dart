import '../../domain/entities/user_entity.dart';

class UserModel extends UserEntity {
  const UserModel({
    required super.id,
    required super.fullName,
    super.email,
    super.phone,
    required super.role,
    super.verified,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] as num).toInt(),
      fullName: (json['full_name'] as String?) ?? '',
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      role: (json['role'] as String?) ?? 'driver',
      verified: (json['verified'] as bool?) ?? true,
    );
  }
}
