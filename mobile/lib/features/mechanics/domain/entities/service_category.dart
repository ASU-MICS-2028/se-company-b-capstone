import 'package:equatable/equatable.dart';

/// A service drivers can search for (`GET /service-categories`).
/// `searchable: false` items (EV high-voltage) are shown but cannot be searched.
class ServiceCategory extends Equatable {
  const ServiceCategory({
    required this.id,
    required this.label,
    required this.searchable,
  });

  final String id;
  final String label;
  final bool searchable;

  @override
  List<Object?> get props => [id, label, searchable];
}
