import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import 'app_banner.dart';

class AppLoadingIndicator extends StatelessWidget {
  const AppLoadingIndicator({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: c.accent),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.base),
            Text(message!, style: AppTypography.small(c.muted)),
          ],
        ],
      ),
    );
  }
}

/// Error banner wrapper using [AppBanner] (`AppBannerType.error`).
class AppErrorBanner extends StatelessWidget {
  const AppErrorBanner({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return AppBanner(
      message: message,
      type: AppBannerType.error,
      actionLabel: onRetry != null ? 'Retry' : null,
      onAction: onRetry,
    );
  }
}

class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: c.card,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 30, color: c.accent),
            ),
            const SizedBox(height: AppSpacing.base),
            Text(
              title,
              style: AppTypography.h2(c.ink),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              subtitle,
              style: AppTypography.small(c.muted),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: AppSpacing.xl),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Placeholder skeleton block (`72px` default) matching Figma `7:948` (`Skeleton block`).
class AppSkeletonBlock extends StatelessWidget {
  const AppSkeletonBlock({
    super.key,
    this.height = 72,
    this.width = double.infinity,
    this.radius = AppRadii.lg,
  });

  final double height;
  final double width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: context.colors.card,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Subtle 8px woven brand band matching Figma `7:948` (`Woven band`, node `8:1179`).
class AppWovenBand extends StatelessWidget {
  const AppWovenBand({super.key, this.height = 8});

  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Row(
        children: [
          Expanded(flex: 4, child: ColoredBox(color: c.accent)),
          Expanded(flex: 2, child: ColoredBox(color: c.warn)),
          Expanded(flex: 3, child: ColoredBox(color: c.ok)),
          Expanded(flex: 1, child: ColoredBox(color: c.overdue)),
          Expanded(flex: 4, child: ColoredBox(color: c.accent)),
        ],
      ),
    );
  }
}

/// Shows a themed floating snackbar matching Figma `7:948` (`Snackbar`, node `101:124`).
void showAppSnackbar(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: (actionLabel != null && onAction != null)
            ? SnackBarAction(
                label: actionLabel,
                textColor: context.colors.accent,
                onPressed: onAction,
              )
            : null,
      ),
    );
}
