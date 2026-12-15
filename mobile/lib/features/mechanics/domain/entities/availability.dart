import 'package:equatable/equatable.dart';

/// Effective availability: the server turns reports older than 24 h into
/// [AvailabilityStatus.unknown], so the app never shows a stale report as current.
enum AvailabilityStatus { available, busy, unavailable, unknown }

class Availability extends Equatable {
  const Availability({required this.status, this.reportedAt});

  final AvailabilityStatus status;

  /// When the mechanic last reported, kept even when the report is stale.
  final DateTime? reportedAt;

  @override
  List<Object?> get props => [status, reportedAt];
}
