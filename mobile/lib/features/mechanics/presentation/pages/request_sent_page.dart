import 'package:flutter/material.dart';

import '../../../../core/widgets/design_system.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/mechanic_display.dart';
import '../widgets/contact_sheet.dart';

/// F12 · Request sent (#216). "View my requests" opens the list where the
/// answer shows; "Back to Mechanics" goes to the search (F1).
class RequestSentPage extends StatelessWidget {
  const RequestSentPage({
    super.key,
    required this.name,
    required this.isDemo,
    required this.onBackToMechanics,
    this.onViewRequests,
    this.onBack,
  });

  final String name;

  /// D-007: "Call the garage" shows the demo sheet, never a number.
  final bool isDemo;
  final VoidCallback onBackToMechanics;
  final VoidCallback? onViewRequests;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          // 112: clear of the floating tab bar, like the other tab screens.
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
            112,
          ),
          children: [
            Row(
              children: [
                Material(
                  color: c.surface,
                  shape: const CircleBorder(),
                  child: IconButton(
                    onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                    tooltip: l10n.commonBack,
                    icon: Icon(Icons.chevron_left, color: c.ink),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Text(l10n.mechMechanic, style: AppTypography.label(c.ink)),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(AppRadii.banner),
                boxShadow: AppShadows.card,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Storyset "checklist" art, shared with D6 · Service logged.
                  const Center(
                    child: AppIllustrationView(AppIllustration.serviceLogged),
                  ),
                  const SizedBox(height: 10),
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.mechRequestSent,
                      textAlign: TextAlign.center,
                      style: AppTypography.h2(c.ink),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.mechRequestSentBody(displayName(name)),
                    textAlign: TextAlign.center,
                    style: AppTypography.small(c.muted),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  if (onViewRequests != null) ...[
                    AppButton(
                      label: l10n.myRequestsView,
                      onPressed: onViewRequests,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  AppButton(
                    label: l10n.mechBackToMechanics,
                    variant: onViewRequests == null
                        ? AppButtonVariant.primary
                        : AppButtonVariant.secondary,
                    onPressed: onBackToMechanics,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    label: l10n.mechCallGarage,
                    variant: AppButtonVariant.secondary,
                    onPressed: () =>
                        showContactSheet(context, name: name, isDemo: isDemo),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
