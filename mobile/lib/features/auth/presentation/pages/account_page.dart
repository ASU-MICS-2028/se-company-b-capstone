import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';

import '../../../../core/comfort/comfort_settings_sheet.dart';
import '../../../../core/widgets/design_system.dart';
import '../../domain/entities/user_entity.dart';
import '../cubit/account_cubit.dart';
import '../cubit/account_state.dart';
import '../widgets/account_deletion_dialog.dart';
import '../../../../l10n/l10n.dart';
import '../../../../l10n/failure_messages.dart';

/// G4 · Account screen (Figma `54:568`).
class AccountPage extends StatelessWidget {
  const AccountPage({super.key, this.onMyRequests});

  /// Opens My requests (the driver's service requests).
  final VoidCallback? onMyRequests;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.stage,
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<AccountCubit, AccountState>(
          builder: (context, state) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                112,
              ),
              children: [
                Text(context.l10n.navAccount, style: AppTypography.h1(c.ink)),
                const SizedBox(height: AppSpacing.base),
                _ProfileCard(
                  state: state,
                  onRetry: () => context.read<AccountCubit>().loadProfile(),
                ),
                if (onMyRequests != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(AppRadii.banner),
                      boxShadow: AppShadows.card,
                    ),
                    child: _DataActionRow(
                      icon: Icons.build_outlined,
                      title: context.l10n.myRequestsTitle,
                      subtitle: context.l10n.myRequestsAccountSubtitle,
                      onTap: onMyRequests!,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                _SectionHeading(context.l10n.accountComfortHeading),
                const SizedBox(height: AppSpacing.sm),
                const ComfortSettingsCard(includeReadAloud: false),
                const SizedBox(height: AppSpacing.xl),
                _SectionHeading(context.l10n.accountDataHeading),
                const SizedBox(height: AppSpacing.sm),
                _YourDataCard(
                  onWhatWeStore: () => _showInfoDialog(
                    context,
                    title: context.l10n.accountWhatWeStore,
                    body: context.l10n.accountWhatWeStoreBody,
                  ),
                  onDeleteRequest: () => _requestDeletion(context),
                ),
                const SizedBox(height: AppSpacing.xl),
                Center(
                  child: TextButton(
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      context.read<AccountCubit>().logOut();
                    },
                    style: TextButton.styleFrom(
                      minimumSize: const Size(120, 48),
                    ),
                    child: Text(
                      context.l10n.accountLogOut,
                      style: AppTypography.label(c.accent),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                // Storyset's free licence asks for credit (see
                // assets/images/illustrations/CREDITS.md). Figma G4.
                Text(
                  context.l10n.accountIllustrationCredit,
                  textAlign: TextAlign.center,
                  style: AppTypography.caption(c.muted),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _requestDeletion(BuildContext context) async {
    final account = context.read<AccountCubit>();
    final router = GoRouter.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AccountDeletionDialog(onDelete: account.deleteAccount),
    );
    if (confirmed == true) {
      try {
        await account.finishDeletion();
      } finally {
        router.go(AppRoutes.login);
      }
    }
  }

  void _showInfoDialog(
    BuildContext context, {
    required String title,
    required String body,
  }) {
    final c = context.colors;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: c.surface,
        title: Text(title, style: AppTypography.h2(c.ink)),
        content: Text(body, style: AppTypography.small(c.muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              context.l10n.commonClose,
              style: AppTypography.label(c.accent),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: AppTypography.bodyFont,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.92,
          color: c.muted,
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.state, required this.onRetry});

  final AccountState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final user = state.user;

    if (state.status == AccountStatus.loading && user == null) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.base),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadii.banner),
          boxShadow: AppShadows.card,
        ),
        child: const Row(
          children: [
            AppSkeletonBlock(height: 44, width: 44, radius: AppRadii.pill),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppSkeletonBlock(height: 16, width: 140),
                  SizedBox(height: 6),
                  AppSkeletonBlock(height: 14, width: 190),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (user != null) _ProfileSummaryCard(user: user),
        if (state.status == AccountStatus.error && state.error != null) ...[
          if (user != null) const SizedBox(height: AppSpacing.md),
          AppBanner(
            type: AppBannerType.warning,
            message: failureMessage(context.l10n, state.error!),
            actionLabel: context.l10n.commonRetry,
            onAction: onRetry,
          ),
        ],
      ],
    );
  }
}

class _ProfileSummaryCard extends StatelessWidget {
  const _ProfileSummaryCard({required this.user});

  final UserEntity user;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final subtitleParts = [
      if (user.contactLabel.isNotEmpty) user.contactLabel,
      _roleLabel(context.l10n, user.role),
    ];

    return Container(
      padding: const EdgeInsets.all(AppSpacing.base),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.banner),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: c.card, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(user.initials, style: AppTypography.label(c.accent)),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.fullName, style: AppTypography.label(c.ink)),
                const SizedBox(height: 2),
                Text(
                  subtitleParts.join(' · '),
                  style: AppTypography.small(c.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _YourDataCard extends StatelessWidget {
  const _YourDataCard({
    required this.onWhatWeStore,
    required this.onDeleteRequest,
  });

  final VoidCallback onWhatWeStore;
  final VoidCallback onDeleteRequest;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.banner),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        children: [
          _DataActionRow(
            icon: Icons.info_outline_rounded,
            title: context.l10n.accountWhatWeStore,
            subtitle: context.l10n.accountWhatWeStoreSummary,
            onTap: onWhatWeStore,
          ),
          _DataActionRow(
            icon: Icons.warning_amber_rounded,
            title: context.l10n.accountDeleteData,
            subtitle: context.l10n.accountDeleteDataSummary,
            onTap: onDeleteRequest,
          ),
        ],
      ),
    );
  }
}

class _DataActionRow extends StatelessWidget {
  const _DataActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.banner),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.base,
          vertical: 14,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: c.card, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Icon(icon, size: 20, color: c.ink),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.label(c.ink)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppTypography.small(c.muted)),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(Icons.chevron_right_rounded, color: c.muted, size: 22),
          ],
        ),
      ),
    );
  }
}

String _roleLabel(AppLocalizations l10n, String role) => switch (role) {
  '' || 'driver' => l10n.roleDriver,
  'mechanic' => l10n.roleMechanic,
  'admin' => l10n.roleAdmin,
  _ => '${role[0].toUpperCase()}${role.substring(1)}',
};
