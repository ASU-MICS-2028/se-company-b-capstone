import 'package:flutter/material.dart';

import '../../../../core/widgets/design_system.dart';

class PhoneCountryOption {
  const PhoneCountryOption({
    required this.isoCode,
    required this.dialCode,
    required this.name,
  });

  final String isoCode;
  final String dialCode;
  final String name;

  static const PhoneCountryOption ghana = PhoneCountryOption(
    isoCode: 'GH',
    dialCode: '+233',
    name: 'Ghana',
  );

  static const List<PhoneCountryOption> supported = [
    ghana,
    PhoneCountryOption(isoCode: 'NG', dialCode: '+234', name: 'Nigeria'),
    PhoneCountryOption(isoCode: 'CI', dialCode: '+225', name: "Côte d'Ivoire"),
    PhoneCountryOption(isoCode: 'TG', dialCode: '+228', name: 'Togo'),
    PhoneCountryOption(isoCode: 'GB', dialCode: '+44', name: 'United Kingdom'),
    PhoneCountryOption(isoCode: 'US', dialCode: '+1', name: 'United States'),
    PhoneCountryOption(isoCode: 'OTHER', dialCode: '+', name: 'Other (+code)'),
  ];
}

/// Compact pill selector for the phone country code (defaults to Ghana +233, D-003/D-004).
class PhoneCountryChip extends StatelessWidget {
  const PhoneCountryChip({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final PhoneCountryOption selected;
  final ValueChanged<PhoneCountryOption> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: 'Phone country ${selected.name} ${selected.dialCode}',
      child: InkWell(
        key: const Key('phone_country_picker'),
        onTap: () => _openPicker(context),
        borderRadius: BorderRadius.circular(AppRadii.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadii.sm),
            border: Border.all(color: c.line, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                selected.isoCode == 'OTHER'
                    ? 'Other +'
                    : '${selected.isoCode} ${selected.dialCode}',
                style: AppTypography.captionBold(c.ink),
              ),
              const SizedBox(width: 2),
              Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: c.muted),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openPicker(BuildContext context) async {
    final c = context.colors;
    final picked = await showModalBottomSheet<PhoneCountryOption>(
      context: context,
      useSafeArea: true,
      backgroundColor: c.stage,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.navPill),
        ),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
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
              Text('Phone country', style: AppTypography.h2(c.ink)),
              const SizedBox(height: AppSpacing.md),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: PhoneCountryOption.supported.length,
                  separatorBuilder: (_, _) => Divider(height: 1, color: c.line),
                  itemBuilder: (context, index) {
                    final option = PhoneCountryOption.supported[index];
                    final isCurrent = option.isoCode == selected.isoCode;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      title: Text(option.name, style: AppTypography.body(c.ink)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            option.dialCode,
                            style: AppTypography.label(c.muted),
                          ),
                          if (isCurrent) ...[
                            const SizedBox(width: 8),
                            Icon(Icons.check_rounded, color: c.accent, size: 20),
                          ],
                        ],
                      ),
                      onTap: () => Navigator.of(sheetContext).pop(option),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );

    if (picked != null) {
      onSelected(picked);
    }
  }
}
