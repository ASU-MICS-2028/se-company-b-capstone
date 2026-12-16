import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  const UserEntity({
    required this.id,
    required this.fullName,
    this.email,
    this.phone,
    required this.role,
    this.verified = true,
  });

  final int id;
  final String fullName;
  final String? email;
  final String? phone;
  final String role;

  /// False until the sign-up code is entered (the API answers 403 until then).
  final bool verified;

  String get firstName {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) {
      return 'there';
    }
    return parts.first;
  }

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      final word = parts.first;
      return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  String get contactLabel => email ?? phone ?? '';

  @override
  List<Object?> get props => [id, fullName, email, phone, role, verified];
}
