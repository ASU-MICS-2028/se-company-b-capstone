import 'package:flutter/material.dart';

import '../../../../core/comfort/comfort_settings_sheet.dart';
import '../../../../core/widgets/design_system.dart';

/// Shared top navigation bar for A1 (Log in) and A3 (Sign up).
class AuthTopBar extends StatelessWidget {
  const AuthTopBar({
    super.key,
    required this.onBack,
  });

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Semantics(
          button: true,
          label: 'Back',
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
