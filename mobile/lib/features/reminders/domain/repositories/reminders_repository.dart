import '../../../../core/result/result.dart';
import '../entities/reminder_entity.dart';

/// Repository contract for Reminders, Snooze, and Honda Maintenance Minder (ADR-006).
abstract interface class RemindersRepository {
  Future<Result<VehicleRemindersEntity>> getVehicleReminders(int vehicleId);

  /// Snoozes a non-overdue reminder up to 30 days from today (D-005).
  Future<Result<ReminderEntity>> snoozeReminder({
    required int vehicleId,
    required String ruleId,
    required String serviceKey,
    required DateTime until,
  });

  Future<Result<List<MinderPromptEntity>>> listMinderPrompts(int vehicleId);

  Future<Result<MinderPromptEntity>> reportMinderPrompt({
    required int vehicleId,
    required String code,
  });

  Future<Result<MinderPromptEntity>> clearMinderPrompt({
    required int vehicleId,
    required int promptId,
  });
}
