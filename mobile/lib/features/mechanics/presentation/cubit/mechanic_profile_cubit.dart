import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/usecases/get_mechanic_profile.dart';
import 'mechanic_profile_state.dart';

/// F7 to F10 · Mechanic profile (US-11).
class MechanicProfileCubit extends Cubit<MechanicProfileState> {
  MechanicProfileCubit({
    required GetMechanicProfile getMechanicProfile,
    required this.mechanicId,
  }) : _getMechanicProfile = getMechanicProfile,
       super(const MechanicProfileLoading());

  final GetMechanicProfile _getMechanicProfile;
  final String mechanicId;

  Future<void> load() async {
    if (state is! MechanicProfileLoading) emit(const MechanicProfileLoading());
    final result = await _getMechanicProfile(mechanicId);
    if (isClosed) return;
    switch (result) {
      case Success(:final value):
        emit(MechanicProfileLoaded(value));
      case Err(failure: ServerFailure(statusCode: 404)):
        emit(const MechanicProfileNotAvailable());
      case Err(:final failure):
        emit(MechanicProfileError(failure.message));
    }
  }
}
