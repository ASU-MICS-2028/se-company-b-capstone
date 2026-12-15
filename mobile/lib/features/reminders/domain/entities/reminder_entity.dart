import 'package:equatable/equatable.dart';

enum ReminderStateKind {
  overdue('overdue'),
  approaching('approaching'),
  ok('ok'),
  unknown('unknown');

  const ReminderStateKind(this.wire);
  final String wire;

  static ReminderStateKind fromWire(String? value) {
    return switch (value) {
      'overdue' => ReminderStateKind.overdue,
      'approaching' => ReminderStateKind.approaching,
      'ok' => ReminderStateKind.ok,
      _ => ReminderStateKind.unknown,
    };
  }
}

enum ReminderTriggerKind {
  time('time'),
  distance('distance'),
  both('both'),
  dashboard('dashboard'),
  notApplicable('n/a');

  const ReminderTriggerKind(this.wire);
  final String wire;

  static ReminderTriggerKind fromWire(String? value) {
    return switch (value) {
      'time' => ReminderTriggerKind.time,
      'distance' => ReminderTriggerKind.distance,
      'both' => ReminderTriggerKind.both,
      'dashboard' => ReminderTriggerKind.dashboard,
      _ => ReminderTriggerKind.notApplicable,
    };
  }
}

enum VehicleScheduleStatus {
  supported('supported'),
  unknown('unknown');

  const VehicleScheduleStatus(this.wire);
  final String wire;

  static VehicleScheduleStatus fromWire(String? value) {
    return value == 'supported'
        ? VehicleScheduleStatus.supported
        : VehicleScheduleStatus.unknown;
  }
}

class ReminderSourceEntity extends Equatable {
  const ReminderSourceEntity({
    required this.sourceId,
    required this.title,
    required this.url,
  });

  final String sourceId;
  final String title;
  final String url;

  @override
  List<Object?> get props => [sourceId, title, url];
}

class ReminderLastServiceEntity extends Equatable {
  const ReminderLastServiceEntity({
    required this.serviceDate,
    this.odometerKm,
  });

  final DateTime serviceDate;
  final int? odometerKm;

  @override
  List<Object?> get props => [serviceDate, odometerKm];
}

/// Full reminder evaluation card matching `GET /api/v1/vehicles/{id}/reminders`
/// (US-05, US-06, US-07).
class ReminderEntity extends Equatable {
  const ReminderEntity({
    required this.serviceKey,
    required this.label,
    required this.state,
    required this.stateLabel,
    required this.trigger,
    required this.explanation,
    this.ruleId,
    this.dueDate,
    this.dueOdometerKm,
    this.intervalMonths,
    this.intervalKm,
    this.lastService,
    this.currentOdometerKm,
    this.odometerStale = false,
    this.missingFields = const [],
    this.sources = const [],
    this.snoozedUntil,
    this.searchService,
    this.helpLink,
  });

  final String? ruleId;
  final String serviceKey;
  final String label;
  final ReminderStateKind state;
  final String stateLabel;
  final ReminderTriggerKind trigger;
  final DateTime? dueDate;
  final int? dueOdometerKm;
  final int? intervalMonths;
  final int? intervalKm;
  final ReminderLastServiceEntity? lastService;
  final int? currentOdometerKm;
  final bool odometerStale;
  final List<String> missingFields;
  final String explanation;
  final List<ReminderSourceEntity> sources;
  final DateTime? snoozedUntil;
  final String? searchService;
  final String? helpLink;

  bool get isOverdue => state == ReminderStateKind.overdue;
  bool get isApproaching => state == ReminderStateKind.approaching;
  bool get isUpToDate => state == ReminderStateKind.ok;
  bool get isUnknown => state == ReminderStateKind.unknown;

  /// Overdue reminders cannot be snoozed (D-005, Figma `E5x`).
  bool get canSnooze => ruleId != null && !isOverdue;

  bool get isSnoozed => snoozedUntil != null && !isOverdue;

  /// Only show "Find a mechanic" when the rule provides a `search_service`
  /// category (hidden for air-filter rules where `search_service` is null).
  bool get hasMechanicSearch =>
      searchService != null && searchService!.trim().isNotEmpty;

  /// Progress percentage toward the due threshold (can exceed `1.0` when overdue,
  /// e.g. `1.62` -> `162%` on `E5x`).
  double? progressRatio({DateTime? evaluatedOn}) {
    double? distRatio;
    if (intervalKm != null &&
        intervalKm! > 0 &&
        currentOdometerKm != null &&
        lastService?.odometerKm != null) {
      final driven = currentOdometerKm! - lastService!.odometerKm!;
      distRatio = driven <= 0 ? 0.0 : driven / intervalKm!;
    } else if (intervalKm != null &&
        intervalKm! > 0 &&
        currentOdometerKm != null &&
        dueOdometerKm != null) {
      final remaining = dueOdometerKm! - currentOdometerKm!;
      distRatio = (intervalKm! - remaining) / intervalKm!;
    }

    double? timeRatio;
    if (dueDate != null && lastService != null) {
      final ref = evaluatedOn ?? DateTime.now();
      final totalDays = dueDate!.difference(lastService!.serviceDate).inDays;
      if (totalDays > 0) {
        final elapsedDays = ref.difference(lastService!.serviceDate).inDays;
        timeRatio = elapsedDays <= 0 ? 0.0 : elapsedDays / totalDays;
      }
    }

    if (distRatio != null && timeRatio != null) {
      return distRatio >= timeRatio ? distRatio : timeRatio;
    }
    return distRatio ?? timeRatio;
  }

  @override
  List<Object?> get props => [
    ruleId,
    serviceKey,
    label,
    state,
    stateLabel,
    trigger,
    dueDate,
    dueOdometerKm,
    intervalMonths,
    intervalKm,
    lastService,
    currentOdometerKm,
    odometerStale,
    missingFields,
    explanation,
    sources,
    snoozedUntil,
    searchService,
    helpLink,
  ];
}

class VehicleRemindersEntity extends Equatable {
  const VehicleRemindersEntity({
    required this.vehicleId,
    required this.evaluatedOn,
    required this.schedule,
    required this.reminders,
  });

  final int vehicleId;
  final DateTime evaluatedOn;
  final VehicleScheduleStatus schedule;
  final List<ReminderEntity> reminders;

  bool get isScheduleSupported => schedule == VehicleScheduleStatus.supported;
  bool get hasStaleOdometer => reminders.any((r) => r.odometerStale);

  @override
  List<Object?> get props => [vehicleId, evaluatedOn, schedule, reminders];
}

/// Active or cleared Honda Maintenance Minder dashboard prompt (E7 / E8).
class MinderPromptEntity extends Equatable {
  const MinderPromptEntity({
    required this.id,
    required this.code,
    required this.reportedAt,
    this.clearedAt,
  });

  final int id;
  final String code;
  final DateTime reportedAt;
  final DateTime? clearedAt;

  bool get isActive => clearedAt == null;

  @override
  List<Object?> get props => [id, code, reportedAt, clearedAt];
}
