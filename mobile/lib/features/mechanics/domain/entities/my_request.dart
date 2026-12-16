import 'package:equatable/equatable.dart';

/// `pending` is "waiting for a reply"; `cancelled` means the driver withdrew
/// it. The API has no expiry.
enum MyRequestStatus { pending, accepted, declined, cancelled }

/// A request the driver sent to a garage (`GET /me/requests`).
class MyRequest extends Equatable {
  const MyRequest({
    required this.id,
    required this.mechanicId,
    required this.mechanicName,
    required this.title,
    required this.status,
    required this.isDemo,
    required this.createdAt,
    this.respondedAt,
    this.mechanicPhone,
  });

  final int id;
  final String mechanicId;
  final String mechanicName;

  /// The service asked for, e.g. "Brake inspection and repair".
  final String title;
  final MyRequestStatus status;

  /// D-007: a demo garage never gets a phone number.
  final bool isDemo;
  final DateTime createdAt;

  /// When the garage accepted or declined; null while pending.
  final DateTime? respondedAt;

  /// Only once accepted (FR-18), and only if the garage's account has one.
  final String? mechanicPhone;

  @override
  List<Object?> get props => [
    id,
    mechanicId,
    mechanicName,
    title,
    status,
    isDemo,
    createdAt,
    respondedAt,
    mechanicPhone,
  ];
}
