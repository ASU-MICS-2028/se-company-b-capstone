import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/design_system.dart';
import '../cubit/search_results_cubit.dart';
import '../cubit/search_results_state.dart';
import '../widgets/mechanic_result_card.dart';
import '../widgets/not_checked_section.dart';

/// F3 · Results (US-08). The first assessed result is the best match.
class SearchResultsPage extends StatelessWidget {
  const SearchResultsPage({
    super.key,
    required this.serviceLabel,
    required this.neighbourhood,
    required this.radiusKm,
    this.onBack,
  });

  final String serviceLabel;
  final String neighbourhood;
  final int radiusKm;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<SearchResultsCubit, SearchResultsState>(
          builder: (context, state) {
            final shownRadius = state is SearchResultsLoaded
                ? state.results.radiusKm
                : radiusKm;
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.xl,
              ),
              children: [
                _Header(
                  title: serviceLabel,
                  subtitle: 'Near $neighbourhood · within $shownRadius km',
                  onBack: onBack ?? () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(height: AppSpacing.md),
                ...switch (state) {
                  SearchResultsLoading() => [
                    const SizedBox(height: AppSpacing.xxl),
                    const AppLoadingIndicator(message: 'Searching…'),
                  ],
                  SearchResultsError(:final message, :final query) => [
                    AppErrorBanner(
                      message: message,
                      onRetry: () =>
                          context.read<SearchResultsCubit>().search(query),
                    ),
                  ],
                  SearchResultsLoaded(:final results) => [
                    if (results.assessed.isEmpty)
                      // Wording agreed on #33. Widening (F4, F5) comes next.
                      AppBanner(
                        message:
                            results.message ?? 'No assessed mechanics here yet',
                      )
                    else ...[
                      const _Overline('BEST MATCH'),
                      const SizedBox(height: AppSpacing.md),
                      MechanicResultCard(match: results.assessed.first),
                      if (results.assessed.length > 1) ...[
                        const SizedBox(height: AppSpacing.md),
                        const _Overline('OTHER OPTIONS'),
                        for (final m in results.assessed.skip(1)) ...[
                          const SizedBox(height: AppSpacing.md),
                          MechanicResultCard(match: m),
                        ],
                      ],
                    ],
                    if (results.notAssessed.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      NotCheckedSection(
                        matches: results.notAssessed,
                        serviceLabel: serviceLabel,
                      ),
                    ],
                  ],
                },
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.subtitle,
    required this.onBack,
  });

  final String title;
  final String subtitle;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Material(
          color: c.surface,
          shape: const CircleBorder(),
          elevation: 0,
          child: IconButton(
            onPressed: onBack,
            tooltip: 'Back',
            icon: Icon(Icons.chevron_left, color: c.ink),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTypography.h2(c.ink)),
              Text(subtitle, style: AppTypography.caption(c.muted)),
            ],
          ),
        ),
      ],
    );
  }
}

class _Overline extends StatelessWidget {
  const _Overline(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTypography.captionBold(
      context.colors.muted,
    ).copyWith(letterSpacing: 1.92),
  );
}
