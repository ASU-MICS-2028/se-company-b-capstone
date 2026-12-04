import 'package:equatable/equatable.dart';

import '../../domain/entities/search_query.dart';
import '../../domain/entities/search_results.dart';

sealed class SearchResultsState extends Equatable {
  const SearchResultsState();

  @override
  List<Object?> get props => const [];
}

final class SearchResultsLoading extends SearchResultsState {
  const SearchResultsLoading();
}

final class SearchResultsLoaded extends SearchResultsState {
  const SearchResultsLoaded(this.query, this.results);

  final SearchQuery query;
  final SearchResults results;

  @override
  List<Object?> get props => [query, results];
}

final class SearchResultsError extends SearchResultsState {
  const SearchResultsError(this.query, this.message, {this.code});

  final SearchQuery query;
  final String message;

  /// Server error code, e.g. `unknown_neighbourhood` (F6, next PR).
  final String? code;

  @override
  List<Object?> get props => [query, message, code];
}
