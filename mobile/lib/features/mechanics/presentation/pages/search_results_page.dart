import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/design_system.dart';
import '../../domain/entities/search_results.dart';
import '../cubit/search_results_cubit.dart';
import '../cubit/search_results_state.dart';
import '../widgets/mechanic_result_card.dart';
import '../widgets/no_results_card.dart';
import '../widgets/not_checked_section.dart';

/// F3 · Results (US-08), with the empty states F4 and F5 (US-10).
class SearchResultsPage extends StatelessWidget {
  const SearchResultsPage({super.key, required this.serviceLabel, this.onBack});

  final String serviceLabel;

  /// Back to F1 (also "Change service or area").
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final back = onBack ?? () => Navigator.of(context).maybePop();
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<SearchResultsCubit, SearchResultsState>(
          builder: (context, state) {
            final cubit = context.read<SearchResultsCubit>();
            final radius = state is SearchResultsLoaded
                ? state.results.radiusKm
                : state.query.radiusKm;
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              children: [
                _Header(
                  title: serviceLabel,
                  subtitle:
                      'Near ${state.query.neighbourhood} · within $radius km',
                  onBack: back,
                ),
                const SizedBox(height: 14),
                ...switch (state) {
                  SearchResultsLoading() => const [
                    SizedBox(height: AppSpacing.xxl),
                    AppLoadingIndicator(message: 'Searching…'),
                  ],
                  SearchResultsError(:final message, :final suggestions) => [
                    AppErrorBanner(
                      message: suggestions.isEmpty
                          ? message
                          : "We don't cover ${state.query.neighbourhood} yet. "
                                'Did you mean one of these?',
                      onRetry: suggestions.isEmpty ? cubit.retry : null,
                    ),
                    if (suggestions.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      _SuggestionChips(
                        names: suggestions,
                        onTap: cubit.useNeighbourhood,
                      ),
                    ],
                  ],
                  SearchResultsLoaded(:final results) =>
                    results.assessed.isEmpty
                        ? _empty(context, state, results, back)
                        : _found(results),
                },
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _found(SearchResults results) => [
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
    if (results.notAssessed.isNotEmpty) ...[
      const SizedBox(height: AppSpacing.md),
      NotCheckedSection(
        matches: results.notAssessed,
        serviceLabel: serviceLabel,
      ),
    ],
  ];

  /// F4 (can widen), F5 (40 km, nothing checked) or "all unavailable".
  /// The title is the server's agreed wording (#33), shown as-is.
  List<Widget> _empty(
    BuildContext context,
    SearchResultsLoaded state,
    SearchResults results,
    VoidCallback changeSearch,
  ) {
    final c = context.colors;
    final cubit = context.read<SearchResultsCubit>();
    final title = results.message ?? 'No assessed mechanics here yet';
    final nextRadius = results.suggestRadiusKm;
    final changeLink = Center(
      child: TextButton(
        onPressed: changeSearch,
        child: Text(
          'Change service or area',
          style: AppTypography.label(c.accent),
        ),
      ),
    );

    // F4: offer the next radius (10 → 20 → 40).
    if (nextRadius != null && !results.allCheckedUnavailable) {
      return [
        NoResultsCard(
          title: title,
          subtitle:
              'No checked mechanic within ${results.radiusKm} km of '
              '${state.query.neighbourhood}.',
        ),
        const SizedBox(height: 14),
        AppButton(
          label: 'Search within $nextRadius km',
          onPressed: () => cubit.widenTo(nextRadius),
        ),
        changeLink,
        if (results.notAssessed.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          NotCheckedSection(
            matches: results.notAssessed,
            serviceLabel: serviceLabel,
          ),
        ],
      ];
    }

    // Checked mechanics exist but all reported unavailable: don't widen.
    // No count: hidden_unavailable includes unchecked mechanics.
    if (results.allCheckedUnavailable) {
      return [
        NoResultsCard(
          title: title,
          subtitle: 'Checked mechanics nearby reported they are unavailable.',
        ),
        const SizedBox(height: 14),
        AppButton(
          label: 'Include unavailable',
          onPressed: cubit.includeUnavailable,
        ),
        changeLink,
      ];
    }

    // F5: 40 km is the widest. Self-reported results are shown, labelled.
    return [
      NoResultsCard(title: title, subtitle: '40 km is the widest search.'),
      if (results.notAssessed.isNotEmpty) ...[
        const SizedBox(height: 14),
        _Overline('NOT CHECKED FOR ${serviceLabel.toUpperCase()}'),
        const SizedBox(height: AppSpacing.xs),
        Text(
          "Nkenten hasn't checked these skills.",
          style: AppTypography.caption(c.muted),
        ),
        for (final m in results.notAssessed) ...[
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerLeft,
            child: AppTag(kind: verificationTag(m.verification)),
          ),
          const SizedBox(height: AppSpacing.xs),
          MechanicResultCard(match: m),
        ],
      ],
      const SizedBox(height: AppSpacing.sm),
      changeLink,
    ];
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

class _SuggestionChips extends StatelessWidget {
  const _SuggestionChips({required this.names, required this.onTap});

  final List<String> names;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final name in names.take(6))
          ActionChip(
            label: Text(name, style: AppTypography.label(c.ink)),
            backgroundColor: c.surface,
            side: BorderSide.none,
            shape: const StadiumBorder(),
            onPressed: () => onTap(name),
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
