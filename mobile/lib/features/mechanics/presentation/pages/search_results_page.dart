import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/design_system.dart';
import '../../domain/entities/search_query.dart';
import '../../domain/entities/search_results.dart';
import '../../domain/entities/service_request.dart';
import '../cubit/search_results_cubit.dart';
import '../cubit/search_results_state.dart';
import '../widgets/mechanic_result_card.dart';
import '../widgets/no_results_card.dart';
import '../widgets/not_checked_section.dart';
import '../widgets/request_service_sheet.dart';
import '../../../../l10n/failure_messages.dart';
import '../../../../l10n/l10n.dart';

/// F3 · Results (US-08), with the empty states F4 and F5 (US-10).
class SearchResultsPage extends StatelessWidget {
  const SearchResultsPage({
    super.key,
    required this.serviceLabel,
    this.onBack,
    this.onOpenMechanic,
    this.onRequestSent,
  });

  final String serviceLabel;

  /// F12: called with the garage's id, name and whether it is a demo.
  final void Function(String id, String name, bool isDemo)? onRequestSent;

  /// Opens a mechanic's profile (F7) by id.
  final ValueChanged<String>? onOpenMechanic;

  /// Back to F1 (also context.l10n.mechChangeSearch).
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
                  subtitle: context.l10n.mechNearWithin(
                    _origin(context, state.query),
                    '$radius',
                  ),
                  onBack: back,
                ),
                const SizedBox(height: 14),
                ...switch (state) {
                  SearchResultsLoading() => [
                    const SizedBox(height: AppSpacing.xxl),
                    AppLoadingIndicator(message: context.l10n.mechSearching),
                  ],
                  SearchResultsError(:final failure, :final suggestions) => [
                    AppErrorBanner(
                      message: suggestions.isEmpty
                          ? failureMessage(context.l10n, failure)
                          : context.l10n.mechUnknownNeighbourhood(
                              state.query.neighbourhood,
                            ),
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
                        : _found(context, state.query, results),
                },
              ],
            );
          },
        ),
      ),
    );
  }

  VoidCallback? _open(MechanicMatch m) =>
      onOpenMechanic == null ? null : () => onOpenMechanic!(m.id);

  List<Widget> _found(
    BuildContext context,
    SearchQuery query,
    SearchResults results,
  ) {
    final best = results.assessed.first;
    return [
      _Overline(context.l10n.mechBestMatch),
      const SizedBox(height: AppSpacing.md),
      MechanicResultCard(
        match: best,
        onTap: _open(best),
        // F11 for the service searched for (#216).
        onRequest: () => _request(context, query, best),
      ),
      if (results.assessed.length > 1) ...[
        const SizedBox(height: AppSpacing.md),
        _Overline(context.l10n.mechOtherOptions),
        for (final m in results.assessed.skip(1)) ...[
          const SizedBox(height: AppSpacing.md),
          MechanicResultCard(match: m, onTap: _open(m)),
        ],
      ],
      if (results.notAssessed.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.md),
        NotCheckedSection(
          matches: results.notAssessed,
          serviceLabel: serviceLabel,
          onOpenMechanic: onOpenMechanic,
        ),
      ],
    ];
  }

  Future<void> _request(
    BuildContext context,
    SearchQuery query,
    MechanicMatch m,
  ) async {
    final sent = await showRequestServiceSheet(
      context,
      request: ServiceRequest(
        mechanicId: m.id,
        serviceId: query.serviceId,
        // A "near me" search sends no area: coordinates stay on the phone.
        neighbourhood: query.location == null ? query.neighbourhood : null,
      ),
      serviceLabel: serviceLabel,
      name: m.name,
    );
    if (sent && context.mounted) onRequestSent?.call(m.id, m.name, m.isDemo);
  }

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
    final l10n = context.l10n;
    // English shows the server's agreed wording as sent; other languages
    // use the app's own titles for the same two cases.
    final title = l10n.localeName == 'en' && results.message != null
        ? results.message!
        : results.allCheckedUnavailable
        ? l10n.mechAllUnavailableTitle
        : l10n.mechNoAssessedHere;
    final nextRadius = results.suggestRadiusKm;
    final changeLink = Center(
      child: TextButton(
        onPressed: changeSearch,
        child: Text(
          context.l10n.mechChangeSearch,
          style: AppTypography.label(c.accent),
        ),
      ),
    );

    // F4: offer the next radius (10 → 20 → 40).
    if (nextRadius != null && !results.allCheckedUnavailable) {
      return [
        NoResultsCard(
          title: title,
          subtitle: l10n.mechNoneWithin(
            '${results.radiusKm}',
            _origin(context, state.query),
          ),
        ),
        const SizedBox(height: 14),
        AppButton(
          label: l10n.mechSearchWithinKm('$nextRadius'),
          onPressed: () => cubit.widenTo(nextRadius),
        ),
        changeLink,
        if (results.notAssessed.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          NotCheckedSection(
            matches: results.notAssessed,
            serviceLabel: serviceLabel,
            onOpenMechanic: onOpenMechanic,
          ),
        ],
      ];
    }

    // Checked mechanics exist but all reported unavailable: don't widen.
    // No count: hidden_unavailable includes unchecked mechanics.
    if (results.allCheckedUnavailable) {
      return [
        NoResultsCard(title: title, subtitle: l10n.mechAllUnavailableBody),
        const SizedBox(height: 14),
        AppButton(
          label: context.l10n.mechIncludeUnavailable,
          onPressed: cubit.includeUnavailable,
        ),
        changeLink,
      ];
    }

    // F5: 40 km is the widest. Self-reported results are shown, labelled.
    return [
      NoResultsCard(title: title, subtitle: l10n.mechWidest),
      if (results.notAssessed.isNotEmpty) ...[
        const SizedBox(height: 14),
        _Overline(l10n.mechNotCheckedForHeading(serviceLabel.toUpperCase())),
        const SizedBox(height: AppSpacing.xs),
        Text(
          context.l10n.mechSkillsNotChecked,
          style: AppTypography.caption(c.muted),
        ),
        for (final m in results.notAssessed) ...[
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerLeft,
            child: AppTag(kind: verificationTag(m.verification)),
          ),
          const SizedBox(height: AppSpacing.xs),
          MechanicResultCard(match: m, onTap: _open(m)),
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
            tooltip: context.l10n.commonBack,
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

/// "you" for a search from the phone's position, else the neighbourhood.
String _origin(BuildContext context, SearchQuery query) =>
    query.location != null ? context.l10n.mechYou : query.neighbourhood;
