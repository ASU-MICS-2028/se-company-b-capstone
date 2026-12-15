import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/service_category.dart';
import '../repositories/mechanics_repository.dart';

/// What the Find a mechanic form needs: services and neighbourhood names.
class SearchOptions extends Equatable {
  const SearchOptions({required this.services, required this.neighbourhoods});

  final List<ServiceCategory> services;
  final List<String> neighbourhoods;

  @override
  List<Object?> get props => [services, neighbourhoods];
}

/// Loads both pick lists for F1. Fails if either request fails.
class GetSearchOptions implements UseCase<SearchOptions, NoParams> {
  const GetSearchOptions(this._repository);

  final MechanicsRepository _repository;

  @override
  Future<Result<SearchOptions>> call([
    NoParams params = const NoParams(),
  ]) async {
    final (services, neighbourhoods) = await (
      _repository.getServiceCategories(),
      _repository.getNeighbourhoods(),
    ).wait;
    return switch ((services, neighbourhoods)) {
      (Success(value: final s), Success(value: final n)) => Success(
        SearchOptions(services: s, neighbourhoods: n),
      ),
      (Err(:final failure), _) || (_, Err(:final failure)) => Err(failure),
    };
  }
}
