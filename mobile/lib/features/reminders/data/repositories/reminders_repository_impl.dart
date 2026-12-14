import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/reminder_entity.dart';
import '../../domain/repositories/reminders_repository.dart';
import '../datasources/reminders_remote_datasource.dart';

class RemindersRepositoryImpl implements RemindersRepository {
  RemindersRepositoryImpl(this._remote);

  final RemindersRemoteDataSource _remote;

  @override
  Future<Result<VehicleRemindersEntity>> getVehicleReminders(
    int vehicleId,
  ) async {
    try {
      final result = await _remote.getVehicleReminders(vehicleId);
      return Success(result);
    } on NetworkException catch (e) {
      return Err(NetworkFailure(e.message));
    } on ApiException catch (e) {
      return Err(_mapError(e));
    }
  }

  @override
  Future<Result<ReminderEntity>> snoozeReminder({
    required int vehicleId,
    required String ruleId,
    required String serviceKey,
    required DateTime until,
  }) async {
    try {
      final updated = await _remote.snoozeReminder(
        vehicleId: vehicleId,
        ruleId: ruleId,
        serviceKey: serviceKey,
        untilIso: _isoDate(until),
      );
      return Success(updated);
    } on NetworkException catch (e) {
      return Err(NetworkFailure(e.message));
    } on ApiException catch (e) {
      return Err(_mapError(e));
    }
  }

  @override
  Future<Result<List<MinderPromptEntity>>> listMinderPrompts(
    int vehicleId,
  ) async {
    try {
      final prompts = await _remote.listMinderPrompts(vehicleId);
      return Success(List<MinderPromptEntity>.unmodifiable(prompts));
    } on NetworkException catch (e) {
      return Err(NetworkFailure(e.message));
    } on ApiException catch (e) {
      return Err(_mapError(e));
    }
  }

  @override
  Future<Result<MinderPromptEntity>> reportMinderPrompt({
    required int vehicleId,
    required String code,
  }) async {
    try {
      final prompt = await _remote.reportMinderPrompt(
        vehicleId: vehicleId,
        code: code,
      );
      return Success(prompt);
    } on NetworkException catch (e) {
      return Err(NetworkFailure(e.message));
    } on ApiException catch (e) {
      return Err(_mapError(e));
    }
  }

  @override
  Future<Result<MinderPromptEntity>> clearMinderPrompt({
    required int vehicleId,
    required int promptId,
  }) async {
    try {
      final prompt = await _remote.clearMinderPrompt(
        vehicleId: vehicleId,
        promptId: promptId,
      );
      return Success(prompt);
    } on NetworkException catch (e) {
      return Err(NetworkFailure(e.message));
    } on ApiException catch (e) {
      return Err(_mapError(e));
    }
  }

  static String _isoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static Failure _mapError(ApiException e) {
    if (e.statusCode == 401) {
      return AuthFailure(e.message, code: e.code);
    }
    if (e.statusCode == 400 || e.statusCode == 409 || e.statusCode == 422) {
      return ValidationFailure(e.message, code: e.code, details: e.details);
    }
    return ServerFailure(e.message, code: e.code, statusCode: e.statusCode);
  }
}
