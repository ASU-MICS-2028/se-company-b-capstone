import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/widgets/design_system.dart';
import '../../../../l10n/l10n.dart';

/// E8 · Report dashboard code bottom sheet for Honda Maintenance Minder (Figma `52:525`).
class ReportMinderCodeSheet extends StatefulWidget {
  const ReportMinderCodeSheet({super.key, required this.onReport});

  final Future<String?> Function(String code) onReport;

  @override
  State<ReportMinderCodeSheet> createState() => _ReportMinderCodeSheetState();
}

class _ReportMinderCodeSheetState extends State<ReportMinderCodeSheet> {
  String _selectedOption = '7';
  final TextEditingController _customController = TextEditingController();
  bool _submitting = false;
  String? _error;
  int _shakeTrigger = 0;

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  String get _effectiveCode {
    if (_selectedOption == 'other') {
      return _customController.text.trim().toUpperCase();
    }
    return _selectedOption;
  }

  String get _buttonLabel {
    if (_selectedOption == 'other') {
      final custom = _customController.text.trim().toUpperCase();
      return custom.isEmpty
          ? context.l10n.minderReportCode
          : context.l10n.minderReportCodeValue(custom);
    }
    return context.l10n.minderReportCodeValue(_selectedOption);
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final code = _effectiveCode;
    if (code.isEmpty) {
      setState(() {
        _error = context.l10n.minderEnterCode;
        _shakeTrigger++;
      });
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    final error = await widget.onReport(code);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _submitting = false;
        _error = error;
        _shakeTrigger++;
      });
    } else {
      Navigator.of(context).pop(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset =
        MediaQuery.viewInsetsOf(context).bottom +
        MediaQuery.viewPaddingOf(context).bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadii.navPill),
        ),
        boxShadow: AppShadows.float,
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        AppSpacing.xl + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: c.line,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              context.l10n.minderWhichCode,
              style: AppTypography.label(c.ink).copyWith(fontSize: 18),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              context.l10n.minderWhichCodeBody,
              style: AppTypography.small(c.muted),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.md),
              AppBanner(type: AppBannerType.error, message: _error!),
            ],
            const SizedBox(height: AppSpacing.md),
            AppOptionTile(
              label: context.l10n.remindersCode('7'),
              hint: context.l10n.minderCode7Hint,
              selected: _selectedOption == '7',
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _selectedOption = '7';
                  _error = null;
                });
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AppOptionTile(
              label: context.l10n.remindersCode('A'),
              hint: context.l10n.minderCodeAHint,
              selected: _selectedOption == 'A',
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _selectedOption = 'A';
                  _error = null;
                });
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AppOptionTile(
              label: context.l10n.remindersCode('2'),
              hint: context.l10n.minderCode2Hint,
              selected: _selectedOption == '2',
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _selectedOption = '2';
                  _error = null;
                });
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AppOptionTile(
              label: context.l10n.minderAnotherCode,
              hint: context.l10n.minderAnotherCodeHint,
              selected: _selectedOption == 'other',
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _selectedOption = 'other';
                  _error = null;
                });
              },
            ),
            if (_selectedOption == 'other') ...[
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                key: const Key('custom_minder_code_input'),
                label: context.l10n.minderDashboardCode,
                controller: _customController,
                hintText: context.l10n.minderCodeHint,
                onChanged: (_) => setState(() => _error = null),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: _buttonLabel,
              isLoading: _submitting,
              shakeTrigger: _shakeTrigger,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
