import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// Inline message banner variants from Figma `7:948` (`Banner`, node `8:1148`).
/// Tinted card (`18px` radius), coloured icon, `ink` text.
enum AppBannerType { info, warning, error, success, offline }

class AppBanner extends StatelessWidget {
  const AppBanner({
    super.key,
    required this.message,
    this.type = AppBannerType.info,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final AppBannerType type;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final Color bg;
    final Color iconColor;
    final IconData icon;

    switch (type) {
      case AppBannerType.info:
        bg = c.unknownTint;
        iconColor = c.unknown;
        icon = Icons.info_outline;
      case AppBannerType.warning:
        bg = c.warnTint;
        iconColor = c.warn;
        icon = Icons.warning_amber_rounded;
      case AppBannerType.error:
        bg = c.overdueTint;
        iconColor = c.overdue;
        icon = Icons.warning_amber_rounded;
      case AppBannerType.success:
        bg = c.okTint;
        iconColor = c.ok;
        icon = Icons.check;
      case AppBannerType.offline:
        bg = c.card;
        iconColor = c.ink;
        icon = Icons.wifi_off_rounded;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.banner),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(message, style: AppTypography.small(c.ink))),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(width: AppSpacing.sm),
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: c.accent,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                minimumSize: const Size(0, 28),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(actionLabel!, style: AppTypography.label(c.accent)),
            ),
          ],
        ],
      ),
    );
  }
}
