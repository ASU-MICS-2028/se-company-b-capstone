import 'package:flutter/material.dart';

import '../../../../core/widgets/design_system.dart';
import '../../domain/entities/service_category.dart';
import '../../../../l10n/l10n.dart';

/// context.l10n.mechWhatDoYouNeed field from F1. Opens a sheet of services; services
/// that cannot be searched yet (EV high-voltage) are listed but disabled.
class ServicePickerField extends StatelessWidget {
  const ServicePickerField({
    super.key,
    required this.services,
    required this.selected,
    required this.onSelected,
  });

  final List<ServiceCategory> services;
  final ServiceCategory? selected;
  final ValueChanged<String> onSelected;

  Future<void> _openSheet(BuildContext context) async {
    final id = await showServicePicker(context, services, selected?.id);
    if (id != null) onSelected(id);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.mechWhatDoYouNeed, style: AppTypography.label(c.ink)),
        const SizedBox(height: 6),
        Semantics(
          button: true,
          label: context.l10n.mechWhatDoYouNeedValue(
            selected?.label ?? context.l10n.mechChooseService,
          ),
          excludeSemantics: true,
          child: InkWell(
            key: const Key('service-picker'),
            borderRadius: BorderRadius.circular(AppRadii.field),
            onTap: () => _openSheet(context),
            child: Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(AppRadii.field),
                border: Border.all(color: c.line, width: 1.5),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      selected?.label ?? context.l10n.mechChooseService,
                      style: AppTypography.body(
                        selected == null ? c.muted : c.ink,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(Icons.arrow_drop_down, color: c.ink),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The F1 sheet of services. Returns the chosen id, or null if dismissed.
/// Also used by F7 to ask which service to request (#216).
Future<String?> showServicePicker(
  BuildContext context,
  List<ServiceCategory> services,
  String? selectedId,
) {
  final c = context.colors;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.75,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.xxl,
          ),
          children: [
            Text(
              context.l10n.mechWhatDoYouNeed,
              style: AppTypography.h2(c.ink),
            ),
            const SizedBox(height: AppSpacing.md),
            for (final s in services) ...[
              Opacity(
                opacity: s.searchable ? 1 : 0.5,
                child: AppOptionTile(
                  label: s.label,
                  hint: s.searchable ? null : context.l10n.mechNotSearchableYet,
                  selected: s.id == selectedId,
                  // Null disables the tile, so screen readers announce it
                  // as unavailable (NFR-04).
                  onTap: s.searchable
                      ? () => Navigator.of(sheetContext).pop(s.id)
                      : null,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ),
      ),
    ),
  );
}
