import 'package:equatable/equatable.dart';

import '../../domain/entities/search_query.dart';
import '../../domain/entities/search_results.dart';

/// Every state knows its query, so the header can always say
/// "Near Osu · within 20 km" and actions can build the next search.
sealed class SearchResultsState extends Equatable {
  const SearchResultsState(this.query);

  final SearchQuery query;

  @override
  List<Object?> get props => [query];
}

final class SearchResultsLoading extends SearchResultsState {
  const SearchResultsLoading(super.query);
}

final class SearchResultsLoaded extends SearchResultsState {
  const SearchResultsLoaded(super.query, this.results);

  final SearchResults results;

  @override
  List<Object?> get props => [query, results];
}

final class SearchResultsError extends SearchResultsState {
  const SearchResultsError(
    super.query,
    this.message, {
    this.code,
    this.suggestions = const [],
  });

  final String message;

  /// Server error code, e.g. `unknown_neighbourhood`.
  final String? code;

  /// For `unknown_neighbourhood`: supported names to try instead (F6).
  final List<String> suggestions;

  @override
  List<Object?> get props => [query, message, code, suggestions];
}
