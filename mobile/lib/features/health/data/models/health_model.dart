import '../../domain/entities/health_entity.dart';

class HealthModel extends HealthEntity {
  const HealthModel({
    required super.status,
    required super.version,
    required super.db,
  });

  factory HealthModel.fromJson(Map<String, dynamic> json) {
    return HealthModel(
      status: json['status'] as String,
      version: json['version'] as String,
      db: json['db'] as String,
    );
  }
}
