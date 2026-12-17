import 'package:flutter/material.dart';

import '../../../../core/comfort/comfort_settings_sheet.dart';
import '../../../../core/widgets/design_system.dart';
import '../../../../l10n/l10n.dart';

/// Shared top navigation bar for A1 (Log in) and A3 (Sign up).
class AuthTopBar extends StatelessWidget {
  const AuthTopBar({super.key, required this.onBack});

  /// Null hides the back button, e.g. on the mechanic app's log-in, which is
  /// its first screen.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (onBack == null)
          const SizedBox(width: 44, height: 44)
        else
          Semantics(
            button: true,
            label: context.l10n.commonBack,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: c.surface,
                shape: BoxShape.circle,
                boxShadow: AppShadows.card,
              ),
              child: Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: onBack,
                  customBorder: const CircleBorder(),
                  child: Icon(
                    Icons.chevron_left_rounded,
                    size: 24,
                    color: c.ink,
                  ),
                ),
              ),
            ),
          ),
        ComfortChipButton(
          onDarkOverlay: false,
          onPressed: () => showComfortSettingsSheet(context),
        ),
      ],
    );
  }
}
