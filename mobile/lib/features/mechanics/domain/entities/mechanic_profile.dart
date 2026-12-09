import 'package:equatable/equatable.dart';

import 'availability.dart';
import 'search_results.dart' show ServiceVerification;

/// One skill on a profile. [assessedOn] is null unless assessed.
class ProfileService extends Equatable {
  const ProfileService({
    required this.category,
    required this.label,
    required this.verification,
    this.assessedOn,
  });

  final String category;
  final String label;
  final ServiceVerification verification;
  final DateTime? assessedOn;

  @override
  List<Object?> get props => [category, label, verification, assessedOn];
}

/// How "Contact this garage" works. D-007: demo records always use the
/// demo dialog and never show a phone number.
enum ContactMode { demoDialog, phone }

/// F7 · Mechanic profile (US-11).
class MechanicProfile extends Equatable {
  const MechanicProfile({
    required this.id,
    required this.name,
    required this.neighbourhood,
    required this.serviceRadiusKm,
    required this.assessedServices,
    required this.otherServices,
    required this.availability,
    required this.contactMode,
    required this.isDemo,
    this.assessedOn,
  });

  final String id;
  final String name;
  final String neighbourhood;
  final double serviceRadiusKm;

  /// Date of the in-person assessment; null if not assessed yet.
  final DateTime? assessedOn;

  /// Checked by Nkenten. Never mixed with [otherServices].
  final List<ProfileService> assessedServices;

  /// Self-reported or pending: not checked yet.
  final List<ProfileService> otherServices;

  final Availability availability;
  final ContactMode contactMode;
  final bool isDemo;

  /// D-007 holds even if the server sent another mode for a demo record.
  bool get usesDemoContact => isDemo || contactMode == ContactMode.demoDialog;

  @override
  List<Object?> get props => [
    id,
    name,
    neighbourhood,
    serviceRadiusKm,
    assessedOn,
    assessedServices,
    otherServices,
    availability,
    contactMode,
    isDemo,
  ];
}
