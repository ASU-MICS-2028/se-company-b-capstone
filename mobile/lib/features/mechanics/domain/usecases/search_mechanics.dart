import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/search_query.dart';
import '../entities/search_results.dart';
import '../repositories/mechanics_repository.dart';

class SearchMechanics implements UseCase<SearchResults, SearchQuery> {
  const SearchMechanics(this._repository);

  final MechanicsRepository _repository;

  @override
  Future<Result<SearchResults>> call(SearchQuery query) =>
      _repository.search(query);
}
