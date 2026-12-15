import 'package:equatable/equatable.dart';

class HealthEntity extends Equatable {
  const HealthEntity({
    required this.status,
    required this.version,
    required this.db,
  });

  final String status;
  final String version;
  final String db;

  @override
  List<Object?> get props => [status, version, db];
}
