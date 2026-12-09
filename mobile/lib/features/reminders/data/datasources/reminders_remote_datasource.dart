import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../models/reminder_dto.dart';

abstract interface class RemindersRemoteDataSource {
  Future<VehicleRemindersDto> getVehicleReminders(int vehicleId);

  Future<ReminderDto> snoozeReminder({
    required int vehicleId,
    required String ruleId,
    required String serviceKey,
    required String untilIso,
  });

  Future<List<MinderPromptDto>> listMinderPrompts(int vehicleId);

  Future<MinderPromptDto> reportMinderPrompt({
    required int vehicleId,
    required String code,
  });

  Future<MinderPromptDto> clearMinderPrompt({
    required int vehicleId,
    required int promptId,
  });
}

class RemindersRemoteDataSourceImpl implements RemindersRemoteDataSource {
  RemindersRemoteDataSourceImpl(this._client);

  final ApiClient _client;

  @override
  Future<VehicleRemindersDto> getVehicleReminders(int vehicleId) async {
    final json = await _client.getJson(
      '/api/v1/vehicles/$vehicleId/reminders',
      authenticated: true,
    );
    return VehicleRemindersDto.fromJson(json);
  }

  @override
  Future<ReminderDto> snoozeReminder({
    required int vehicleId,
    required String ruleId,
    required String serviceKey,
    required String untilIso,
  }) async {
    final decoded = await _client.postJson(
      '/api/v1/vehicles/$vehicleId/reminders/$ruleId/snooze',
      body: {'service_key': serviceKey, 'until': untilIso},
      authenticated: true,
    );
    if (decoded is Map<String, dynamic>) {
      return ReminderDto.fromJson(decoded);
    }
    throw const ApiException(
      statusCode: 200,
      code: 'invalid_response',
      message: 'Expected reminder object response',
    );
  }

  @override
  Future<List<MinderPromptDto>> listMinderPrompts(int vehicleId) async {
    final list = await _client.getList(
      '/api/v1/vehicles/$vehicleId/minder-prompts',
      authenticated: true,
    );
    return list
        .whereType<Map<String, dynamic>>()
        .map(MinderPromptDto.fromJson)
        .toList();
  }

  @override
  Future<MinderPromptDto> reportMinderPrompt({
    required int vehicleId,
    required String code,
  }) async {
    final decoded = await _client.postJson(
      '/api/v1/vehicles/$vehicleId/minder-prompts',
      body: {'code': code},
      authenticated: true,
    );
    if (decoded is Map<String, dynamic>) {
      return MinderPromptDto.fromJson(decoded);
    }
    throw const ApiException(
      statusCode: 201,
      code: 'invalid_response',
      message: 'Expected minder prompt object response',
    );
  }

  @override
  Future<MinderPromptDto> clearMinderPrompt({
    required int vehicleId,
    required int promptId,
  }) async {
    final decoded = await _client.postJson(
      '/api/v1/vehicles/$vehicleId/minder-prompts/$promptId/clear',
      body: const {},
      authenticated: true,
    );
    if (decoded is Map<String, dynamic>) {
      return MinderPromptDto.fromJson(decoded);
    }
    throw const ApiException(
      statusCode: 200,
      code: 'invalid_response',
      message: 'Expected minder prompt object response',
    );
  }
}
