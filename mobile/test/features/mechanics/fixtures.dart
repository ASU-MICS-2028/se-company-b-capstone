import 'package:autocare_mobile/features/mechanics/domain/entities/availability.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/search_results.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/service_category.dart';

const brakes = ServiceCategory(
  id: 'brake_service',
  label: 'Brake service',
  searchable: true,
);
const evHighVoltage = ServiceCategory(
  id: 'ev_high_voltage',
  label: 'EV high-voltage',
  searchable: false,
);

MechanicMatch match({
  String id = 'M01',
  String name = 'DEMO - Kojo Auto Works',
  String neighbourhood = 'Osu',
  double distanceKm = 0,
  AvailabilityStatus status = AvailabilityStatus.available,
  DateTime? reportedAt,
  ServiceVerification verification = ServiceVerification.assessed,
  bool isDemo = true,
}) => MechanicMatch(
  id: id,
  name: name,
  neighbourhood: neighbourhood,
  distanceKm: distanceKm,
  availability: Availability(status: status, reportedAt: reportedAt),
  verification: verification,
  isDemo: isDemo,
);

/// The contract's example search response (docs/api/contract.md).
const searchJson = {
  'service': 'brake_service',
  'radius_km': 10,
  'origin_precision': 'neighbourhood',
  'assessed': [
    {
      'id': 'M01',
      'name': 'DEMO - Kojo Auto Works',
      'neighbourhood': 'Osu',
      'distance_km': 0.0,
      'availability': {
        'status': 'available',
        'reported_status': 'available',
        'reported_at': '2026-11-23T06:00:00Z',
      },
      'assessment_status': 'assessed',
      'service_verification': 'assessed',
      'assessed_on': '2026-11-15',
      'is_demo': true,
    },
  ],
  'not_assessed': [
    {
      'id': 'M05',
      'name': 'Adenta Auto Electricals',
      'neighbourhood': 'Adenta',
      'distance_km': 9.8,
      'availability': {
        'status': 'unknown',
        'reported_status': null,
        'reported_at': null,
      },
      'assessment_status': 'pending',
      'service_verification': 'pending',
      'assessed_on': null,
      'is_demo': false,
    },
  ],
  'suggest_radius_km': null,
  'hidden_unavailable': 1,
  'message': null,
};
