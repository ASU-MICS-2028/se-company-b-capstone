import 'package:equatable/equatable.dart';

/// F11 · What the driver asks a garage for (#216): the service they searched
/// for and, if they searched by name, their neighbourhood.
class ServiceRequest extends Equatable {
  const ServiceRequest({
    required this.mechanicId,
    required this.serviceId,
    this.neighbourhood,
  });

  final String mechanicId;
  final String serviceId;

  /// Null after a "near me" search: coordinates are never sent here.
  final String? neighbourhood;

  @override
  List<Object?> get props => [mechanicId, serviceId, neighbourhood];
}
