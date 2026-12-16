import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../l10n/l10n.dart';
import '../widgets/design_system.dart';
import 'app_language.dart';
import 'comfort_cubit.dart';
import 'comfort_state.dart';

/// Opens the A5 Comfort settings bottom sheet (Figma `100:618`).
Future<void> showComfortSettingsSheet(BuildContext context) {
  final comfortCubit = context.read<ComfortCubit>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => BlocProvider<ComfortCubit>.value(
      value: comfortCubit,
      child: const ComfortSettingsSheet(),
    ),
  );
}

/// Circular `Aa` button shown in the top-right of Section A screens.
class ComfortChipButton extends StatelessWidget {
  const ComfortChipButton({
    super.key,
    required this.onPressed,
    this.onDarkOverlay = false,
  });

  final VoidCallback onPressed;
  final bool onDarkOverlay;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bg = onDarkOverlay
        ? Colors.white.withValues(alpha: 0.18)
        : Colors.transparent;
    final border = onDarkOverlay
        ? Colors.white.withValues(alpha: 0.50)
        : c.line;
    final fg = onDarkOverlay ? Colors.white : c.muted;

    return Semantics(
      button: true,
      label: context.l10n.comfortButtonLabel,
      child: Tooltip(
        message: context.l10n.comfortButtonLabel,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onPressed();
          },
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: bg,
                  shape: BoxShape.circle,
                  border: Border.all(color: border, width: 1),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Aa', // l10n-ignore: icon glyph
                  style: TextStyle(
                    fontFamily: AppTypography.bodyFont,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1,
                    color: fg,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Reusable card containing the comfort toggle rows (shared by A5 sheet & G4 Account).
class ComfortSettingsCard extends StatelessWidget {
  const ComfortSettingsCard({super.key, this.includeReadAloud = true});

  final bool includeReadAloud;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return BlocBuilder<ComfortCubit, ComfortState>(
      builder: (context, state) {
        final cubit = context.read<ComfortCubit>();
        final l10n = context.l10n;
        final items = <_ComfortToggleItem>[
          _ComfortToggleItem(
            title: l10n.comfortLargerText,
            subtitle: l10n.comfortLargerTextHint,
            value: state.largerText,
            onChanged: cubit.setLargerText,
          ),
          _ComfortToggleItem(
            title: l10n.comfortHighContrast,
            subtitle: l10n.comfortHighContrastHint,
            value: state.highContrast,
            onChanged: cubit.setHighContrast,
          ),
          if (includeReadAloud)
            _ComfortToggleItem(
              title: l10n.comfortReadAloud,
              subtitle: l10n.comfortReadAloudHint,
              value: state.readAloud,
              onChanged: cubit.setReadAloud,
            ),
          _ComfortToggleItem(
            title: l10n.comfortReduceMotion,
            subtitle: l10n.comfortReduceMotionHint,
            value: state.reduceMotion,
            onChanged: cubit.setReduceMotion,
          ),
          _ComfortToggleItem(
            title: l10n.comfortDarkMode,
            subtitle: l10n.comfortDarkModeHint,
            value: state.darkMode,
            onChanged: cubit.setDarkMode,
          ),
        ];

        return Container(
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadii.banner),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final item in items) _ComfortToggleRow(item: item),
              _ComfortLanguageRow(
                value: state.language,
                onChanged: cubit.setLanguage,
              ),
            ],
          ),
        );
      },
    );
  }
}

class ComfortSettingsSheet extends StatelessWidget {
  const ComfortSettingsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Container(
        decoration: BoxDecoration(
          color: c.stage,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadii.navPill),
          ),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.lg + bottomInset,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.line,
                    borderRadius: BorderRadius.circular(AppRadii.xs),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.base),
              Text(
                context.l10n.comfortSheetTitle,
                style: AppTypography.h1(c.ink),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                context.l10n.comfortSheetSubtitle,
                style: AppTypography.small(c.muted),
              ),
              const SizedBox(height: AppSpacing.base),
              const ComfortSettingsCard(includeReadAloud: false),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: context.l10n.commonDone,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ComfortToggleItem {
  const _ComfortToggleItem({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
}

class _ComfortToggleRow extends StatelessWidget {
  const _ComfortToggleRow({required this.item});

  final _ComfortToggleItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    void handleChange(bool next) {
      HapticFeedback.selectionClick();
      item.onChanged(next);
    }

    // MergeSemantics gives the switch the row's title and subtitle as its
    // label, so a screen reader says "Dark mode, switch, off" (NFR-04, #167).
    return MergeSemantics(
      child: InkWell(
        onTap: () => handleChange(!item.value),
        borderRadius: BorderRadius.circular(AppRadii.banner),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.base,
            vertical: 14,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title, style: AppTypography.label(c.ink)),
                    const SizedBox(height: 2),
                    Text(item.subtitle, style: AppTypography.small(c.muted)),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Switch.adaptive(
                value: item.value,
                onChanged: handleChange,
                activeThumbColor: c.onAccent,
                activeTrackColor: c.accent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ComfortLanguageRow extends StatelessWidget {
  const _ComfortLanguageRow({required this.value, required this.onChanged});

  final AppLanguage value;
  final ValueChanged<AppLanguage> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final options = {
      AppLanguage.system: l10n.comfortLanguageSystem,
      AppLanguage.english: l10n.comfortLanguageEnglish,
      AppLanguage.french: l10n.comfortLanguageFrench,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.base,
        vertical: 14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.comfortLanguage, style: AppTypography.label(c.ink)),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final entry in options.entries)
                ChoiceChip(
                  label: Text(entry.value),
                  selected: value == entry.key,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    onChanged(entry.key);
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
