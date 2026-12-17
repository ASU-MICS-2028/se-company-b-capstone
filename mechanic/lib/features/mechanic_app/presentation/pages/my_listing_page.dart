import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/theme/app_tokens.dart';
import 'package:autocare_mobile/core/theme/app_typography.dart';
import 'package:autocare_mobile/core/widgets/app_banner.dart';
import 'package:autocare_mobile/core/widgets/app_button.dart';
import 'package:autocare_mobile/core/widgets/app_feedback.dart';
import 'package:autocare_mobile/core/widgets/app_option_tile.dart';
import 'package:autocare_mobile/core/widgets/app_tag.dart';
import 'package:autocare_mobile/l10n/failure_messages.dart';
import 'package:autocare_mobile/l10n/formatters.dart';
import 'package:autocare_mobile/l10n/l10n.dart';
import '../../domain/entities/my_listing.dart';
import '../cubit/my_listing_cubit.dart';
import '../cubit/my_listing_state.dart';

/// M1 · My availability, M2 · Availability saved, M3 · Listing paused.
class MyListingPage extends StatelessWidget {
  const MyListingPage({super.key, required this.onLogOut});

  final VoidCallback onLogOut;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.stage,
      body: BlocBuilder<MyListingCubit, MyListingState>(
        builder: (context, state) => switch (state.status) {
          MyListingStatus.loading => const SafeArea(
            child: AppLoadingIndicator(),
          ),
          MyListingStatus.failure => _LoadFailure(
            failure: state.loadFailure,
            onRetry: () => context.read<MyListingCubit>().load(),
            onLogOut: onLogOut,
          ),
          MyListingStatus.loaded => _Loaded(state: state, onLogOut: onLogOut),
        },
      ),
    );
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.state, required this.onLogOut});

  final MyListingState state;
  final VoidCallback onLogOut;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final listing = state.listing!;
    final cubit = context.read<MyListingCubit>();
    final paused = listing.paused;

    return RefreshIndicator(
      onRefresh: cubit.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          _Header(listing: listing, onLogOut: onLogOut),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.xl,
              AppSpacing.xl,
              AppSpacing.xxl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!paused && !listing.published) ...[
                  AppBanner(message: l10n.mlNotPublished),
                  const SizedBox(height: AppSpacing.lg),
                ],
                if (paused) ...[
                  AppBanner(
                    type: AppBannerType.error,
                    message: [
                      l10n.mlPaused,
                      if (listing.pausedReason case final reason?)
                        l10n.mlPausedReason(reason),
                    ].join('\n'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ] else if (state.justSaved &&
                    listing.reportedStatus != null) ...[
                  _SavedBanner(
                    message: l10n.mlSaved(
                      _statusLabel(context, listing.reportedStatus!),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                if (state.saveFailure case final failure?) ...[
                  AppBanner(
                    type: AppBannerType.error,
                    message: failureMessage(l10n, failure),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                Text(
                  l10n.mlRightNow,
                  // Figma M1 sets this question in the body face, bold.
                  style: AppTypography.label(c.ink).copyWith(fontSize: 18),
                ),
                const SizedBox(height: AppSpacing.md),
                Opacity(
                  opacity: paused ? 0.5 : 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final option in ReportableAvailability.values) ...[
                        AppOptionTile(
                          label: _statusLabel(context, option),
                          hint: _statusHint(context, option),
                          selected: state.selected == option,
                          onTap: paused || state.saving
                              ? null
                              : () => cubit.select(option),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                AppButton(
                  label: l10n.mlUpdate,
                  isLoading: state.saving,
                  onPressed: state.canSave ? cubit.save : null,
                ),
                const SizedBox(height: AppSpacing.base),
                Text(
                  _footnote(context, state),
                  style: AppTypography.small(c.muted),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(l10n.mlPhoneShared, style: AppTypography.small(c.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _footnote(BuildContext context, MyListingState state) {
    final l10n = context.l10n;
    final listing = state.listing!;
    if (listing.paused) return l10n.mlPausedFooter;
    if (state.justSaved) return l10n.mlLastUpdatedJustNow;
    final at = listing.reportedAt;
    if (at == null) return l10n.mlNeverReported;
    return l10n.mlLastUpdated(
      formatDayTime(Localizations.localeOf(context), at),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.listing, required this.onLogOut});

  final MyListing listing;
  final VoidCallback onLogOut;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    return ColoredBox(
      color: c.card,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.base,
            AppSpacing.sm,
            AppSpacing.xl,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.mlOverline,
                        style: AppTypography.overline(c.accent),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: [
                          Text(
                            listing.name,
                            style: AppTypography.display(c.ink),
                          ),
                          if (listing.isDemo)
                            const AppTag(kind: AppTagKind.demo),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppTag(
                        kind: listing.paused
                            ? AppTagKind.suspended
                            : listing.hasAssessedService
                            ? AppTagKind.assessed
                            : AppTagKind.pending,
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                onPressed: onLogOut,
                tooltip: l10n.accountLogOut,
                icon: Icon(Icons.logout, color: c.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// M2's dark confirmation, shown in place until the mechanic changes option.
class _SavedBanner extends StatelessWidget {
  const _SavedBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.ink,
          borderRadius: BorderRadius.circular(AppRadii.banner),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.check, size: 20, color: c.stage),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(message, style: AppTypography.small(c.stage))),
          ],
        ),
      ),
    );
  }
}

class _LoadFailure extends StatelessWidget {
  const _LoadFailure({
    required this.failure,
    required this.onRetry,
    required this.onLogOut,
  });

  final Failure? failure;
  final VoidCallback onRetry;
  final VoidCallback onLogOut;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final f = failure;
    final noListing =
        f is ServerFailure && f.statusCode == 404 && f.code == 'not_found';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onLogOut,
                icon: const Icon(Icons.logout),
                label: Text(l10n.accountLogOut),
              ),
            ),
            const SizedBox(height: AppSpacing.base),
            if (noListing)
              AppBanner(type: AppBannerType.info, message: l10n.mlNoListing)
            else
              AppErrorBanner(
                message: f == null
                    ? l10n.errorGeneric
                    : failureMessage(l10n, f),
                onRetry: onRetry,
              ),
          ],
        ),
      ),
    );
  }
}

String _statusLabel(BuildContext context, ReportableAvailability status) {
  final l10n = context.l10n;
  return switch (status) {
    ReportableAvailability.available => l10n.mechAvailable,
    ReportableAvailability.busy => l10n.mechBusy,
    ReportableAvailability.unavailable => l10n.mechUnavailable,
  };
}

String _statusHint(BuildContext context, ReportableAvailability status) {
  final l10n = context.l10n;
  return switch (status) {
    ReportableAvailability.available => l10n.mlAvailableHint,
    ReportableAvailability.busy => l10n.mlBusyHint,
    ReportableAvailability.unavailable => l10n.mlUnavailableHint,
  };
}
