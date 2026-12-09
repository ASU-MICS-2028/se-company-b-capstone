import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  const UserEntity({
    required this.id,
    required this.fullName,
    this.email,
    this.phone,
    required this.role,
  });

  final int id;
  final String fullName;
  final String? email;
  final String? phone;
  final String role;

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

  String get displayRole {
    if (role.isEmpty) return 'Driver';
    return '${role[0].toUpperCase()}${role.substring(1)}';
  }

  @override
  List<Object?> get props => [id, fullName, email, phone, role];
}
