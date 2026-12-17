import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';

/// F11 · Confirm request (#216).
sealed class RequestServiceState extends Equatable {
  const RequestServiceState();

  @override
  List<Object?> get props => [];
}

final class RequestServiceIdle extends RequestServiceState {
  const RequestServiceIdle();
}

final class RequestServiceSending extends RequestServiceState {
  const RequestServiceSending();
}

/// F12 comes next.
final class RequestServiceSent extends RequestServiceState {
  const RequestServiceSent();
}

/// Offline, already asked (`request_pending`) or paused (`listing_paused`).
/// The sheet stays open so the driver can try again or close it.
final class RequestServiceFailed extends RequestServiceState {
  const RequestServiceFailed(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
