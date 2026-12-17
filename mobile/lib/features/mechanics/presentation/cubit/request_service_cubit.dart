import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../domain/entities/service_request.dart';
import '../../domain/usecases/request_service.dart';
import 'request_service_state.dart';

/// F11 · Send request (#216).
class RequestServiceCubit extends Cubit<RequestServiceState> {
  RequestServiceCubit({required RequestService requestService})
    : _requestService = requestService,
      super(const RequestServiceIdle());

  final RequestService _requestService;

  Future<void> send(ServiceRequest request) async {
    if (state is RequestServiceSending) return; // no double taps
    emit(const RequestServiceSending());
    final result = await _requestService(request);
    if (isClosed) return;
    emit(switch (result) {
      Success() => const RequestServiceSent(),
      Err(:final failure) => RequestServiceFailed(failure),
    });
  }

  /// A new sheet starts clean.
  void reset() => emit(const RequestServiceIdle());
}
