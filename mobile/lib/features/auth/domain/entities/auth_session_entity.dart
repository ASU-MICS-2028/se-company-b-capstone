import 'package:equatable/equatable.dart';

import 'user_entity.dart';

class AuthSessionEntity extends Equatable {
  const AuthSessionEntity({
    required this.accessToken,
    required this.expiresIn,
    required this.user,
    this.refreshToken,
  });

  final String accessToken;
  final int expiresIn;
  final UserEntity user;
  final String? refreshToken;

  @override
  List<Object?> get props => [accessToken, expiresIn, user, refreshToken];
}
