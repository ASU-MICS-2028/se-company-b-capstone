import '../../domain/entities/reminder_entity.dart';

class ReminderDto extends ReminderEntity {
  const ReminderDto({
    required super.serviceKey,
    required super.label,
    required super.state,
    required super.stateLabel,
    required super.trigger,
    required super.explanation,
    super.ruleId,
    super.dueDate,
    super.dueOdometerKm,
    super.intervalMonths,
    super.intervalKm,
    super.lastService,
    super.currentOdometerKm,
    super.odometerStale,
    super.missingFields,
    super.sources,
    super.snoozedUntil,
    super.searchService,
    super.helpLink,
  });

  factory ReminderDto.fromJson(Map<String, dynamic> json) {
    final rawLast = json['last_service'];
    ReminderLastServiceEntity? lastService;
    if (rawLast is Map<String, dynamic> && rawLast['service_date'] != null) {
      final parsedDate = DateTime.tryParse(rawLast['service_date'] as String);
      if (parsedDate != null) {
        lastService = ReminderLastServiceEntity(
          serviceDate: parsedDate,
          odometerKm: _asInt(rawLast['odometer_km']),
        );
      }
    }

    final rawSources = (json['sources'] as List<dynamic>?) ?? const [];
    final sources = rawSources
        .whereType<Map<String, dynamic>>()
        .map(
          (s) => ReminderSourceEntity(
            sourceId: (s['source_id'] as String?) ?? '',
            title: (s['title'] as String?) ?? '',
            url: (s['url'] as String?) ?? '',
          ),
        )
        .toList();

    final rawMissing = (json['missing_fields'] as List<dynamic>?) ?? const [];
    final missingFields = rawMissing.map((e) => e.toString()).toList();

    return ReminderDto(
      ruleId: json['rule_id'] as String?,
      serviceKey: (json['service_key'] as String?) ?? 'other',
      label: (json['label'] as String?) ?? 'Maintenance item',
      state: ReminderStateKind.fromWire(json['state'] as String?),
      stateLabel: (json['state_label'] as String?) ?? 'Unknown',
      trigger: ReminderTriggerKind.fromWire(json['trigger'] as String?),
      dueDate: _parseDate(json['due_date']),
      dueOdometerKm: _asInt(json['due_odometer_km']),
      intervalMonths: _asInt(json['interval_months']),
      intervalKm: _asInt(json['interval_km']),
      lastService: lastService,
      currentOdometerKm: _asInt(json['current_odometer_km']),
      odometerStale: (json['odometer_stale'] as bool?) ?? false,
      missingFields: List<String>.unmodifiable(missingFields),
      explanation: (json['explanation'] as String?) ?? '',
      sources: List<ReminderSourceEntity>.unmodifiable(sources),
      snoozedUntil: _parseDate(json['snoozed_until']),
      searchService: json['search_service'] as String?,
      helpLink: json['help_link'] as String?,
    );
  }

  static DateTime? _parseDate(Object? raw) {
    if (raw is String && raw.isNotEmpty) {
      return DateTime.tryParse(raw);
    }
    return null;
  }

  static int? _asInt(Object? raw) {
    if (raw == null) return null;
    if (raw is int) return raw;
    if (raw is num) return raw.round();
    if (raw is String) return double.tryParse(raw)?.round();
    return null;
  }
}

class VehicleRemindersDto extends VehicleRemindersEntity {
  const VehicleRemindersDto({
    required super.vehicleId,
    required super.evaluatedOn,
    required super.schedule,
    required super.reminders,
  });

  factory VehicleRemindersDto.fromJson(Map<String, dynamic> json) {
    final rawReminders = (json['reminders'] as List<dynamic>?) ?? const [];
    final reminders = rawReminders
        .whereType<Map<String, dynamic>>()
        .map(ReminderDto.fromJson)
        .toList();

    return VehicleRemindersDto(
      vehicleId: (json['vehicle_id'] as int?) ?? 0,
      evaluatedOn: json['evaluated_on'] != null
          ? (DateTime.tryParse(json['evaluated_on'] as String) ??
                DateTime.now())
          : DateTime.now(),
      schedule: VehicleScheduleStatus.fromWire(json['schedule'] as String?),
      reminders: List<ReminderEntity>.unmodifiable(reminders),
    );
  }
}

class MinderPromptDto extends MinderPromptEntity {
  const MinderPromptDto({
    required super.id,
    required super.code,
    required super.reportedAt,
    super.clearedAt,
  });

  factory MinderPromptDto.fromJson(Map<String, dynamic> json) {
    return MinderPromptDto(
      id: (json['id'] as int?) ?? 0,
      code: (json['code'] as String?) ?? '',
      reportedAt: json['reported_at'] != null
          ? (DateTime.tryParse(json['reported_at'] as String) ??
                DateTime.now().toUtc())
          : DateTime.now().toUtc(),
      clearedAt: json['cleared_at'] != null
          ? DateTime.tryParse(json['cleared_at'] as String)
          : null,
    );
  }
}
