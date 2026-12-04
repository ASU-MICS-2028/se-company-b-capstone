import '../../../../core/result/result.dart';
import '../entities/search_query.dart';
import '../entities/search_results.dart';
import '../entities/service_category.dart';

abstract interface class MechanicsRepository {
  Future<Result<List<ServiceCategory>>> getServiceCategories();

  Future<Result<List<String>>> getNeighbourhoods();

  Future<Result<SearchResults>> search(SearchQuery query);
}
