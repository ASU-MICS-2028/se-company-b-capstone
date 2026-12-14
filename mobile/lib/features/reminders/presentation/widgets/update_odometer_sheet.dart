import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/result/result.dart';
import '../../../../core/widgets/design_system.dart';
import '../../../service_logs/domain/entities/service_log_inputs.dart';
import '../../../service_logs/domain/validators/service_log_validator.dart';
import '../../../../l10n/formatters.dart';
import '../../../../l10n/enum_labels.dart';
import '../../../../l10n/l10n.dart';
import '../../../../core/validation/odometer_input_error.dart';
import '../../../../l10n/failure_messages.dart';

/// Result returned when [UpdateOdometerSheet] successfully saves a reading.
class UpdateOdometerResult {
  const UpdateOdometerResult({
    required this.odometerKm,
    required this.savedOffline,
  });

  final int odometerKm;
  final bool savedOffline;
}

/// E6 · Update odometer bottom sheet (Figma `52:460`, US-04 / US-05 / ADR-007).
class UpdateOdometerSheet extends StatefulWidget {
  const UpdateOdometerSheet({
    super.key,
    required this.onSave,
    this.latestOdometerKm,
    this.latestOdometerDate,
  });

  final Future<Result<SaveOdometerReadingOutcome>> Function({
    required int odometerKm,
    required bool confirmLower,
    required bool confirmJump,
  })
  onSave;

  final int? latestOdometerKm;
  final DateTime? latestOdometerDate;

  @override
  State<UpdateOdometerSheet> createState() => _UpdateOdometerSheetState();
}

class _UpdateOdometerSheetState extends State<UpdateOdometerSheet> {
  final TextEditingController _controller = TextEditingController();
  bool _saving = false;
  String? _fieldError;
  OdometerConfirmationReason? _confirmationReason;
  int? _confirmationLatestKm;
  String? _confirmationMessage;
  int _shakeTrigger = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit({
    bool confirmLower = false,
    bool confirmJump = false,
  }) async {
    if (_saving) return;

    final raw = _controller.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _fieldError = context.l10n.odometerEnterCurrent;
        _shakeTrigger++;
      });
      return;
    }

    final parsed = ServiceLogValidator.parseOptionalOdometer(raw);
    if (parsed.error != null || parsed.value == null) {
      setState(() {
        _fieldError = odometerErrorText(
          context.l10n,
          parsed.error ?? OdometerInputError.notWholeNumber,
          serviceLog: true,
        );
        _shakeTrigger++;
      });
      return;
    }

    final km = parsed.value!;
    setState(() {
      _saving = true;
      _fieldError = null;
    });

    final res = await widget.onSave(
      odometerKm: km,
      confirmLower: confirmLower,
      confirmJump: confirmJump,
    );
    if (!mounted) return;

    switch (res) {
      case Success(:final value):
        if (value.needsConfirmation) {
          setState(() {
            _saving = false;
            _confirmationReason = value.confirmationReason;
            _confirmationLatestKm =
                value.latestOdometerKm ?? widget.latestOdometerKm;
            _confirmationMessage = value.confirmationMessage;
            _shakeTrigger++;
          });
          return;
        }
        Navigator.of(context).pop(
          UpdateOdometerResult(
            odometerKm: km,
            savedOffline: value.savedOffline,
          ),
        );
      case Err(:final failure):
        setState(() {
          _saving = false;
          _fieldError = failureMessage(context.l10n, failure);
          _shakeTrigger++;
        });
    }
  }

  void _showWhereToFindHelp() {
    final c = context.colors;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: c.surface,
        title: Text(
          context.l10n.odometerWhereToFind,
          style: AppTypography.h2(c.ink),
        ),
        content: Text(
          context.l10n.odometerWhereToFindBody,
          style: AppTypography.small(c.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              context.l10n.commonGotIt,
              style: AppTypography.label(c.accent),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset =
        MediaQuery.viewInsetsOf(context).bottom +
        MediaQuery.viewPaddingOf(context).bottom;

    final String helper;
    if (_fieldError != null) {
      helper = _fieldError!;
    } else if (widget.latestOdometerKm != null) {
      final km = ServiceLogValidator.formatKm(widget.latestOdometerKm!);
      helper = widget.latestOdometerDate != null
          ? context.l10n.odometerLastReadingOn(
              km,
              formatDisplayDate(
                Localizations.localeOf(context),
                widget.latestOdometerDate!,
              ),
            )
          : context.l10n.odometerLastReading(km);
    } else {
      helper = context.l10n.odometerEnterTotal;
    }

    final enteredKm = ServiceLogValidator.parseOptionalOdometer(
      _controller.text,
    ).value;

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
              context.l10n.remindersUpdateOdometer,
              style: AppTypography.label(c.ink).copyWith(fontSize: 18),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              context.l10n.odometerReadingToday,
              style: AppTypography.label(c.ink),
            ),
            const SizedBox(height: 6),
            TextField(
              key: const Key('update_odometer_input'),
              controller: _controller,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d\s,]')),
              ],
              style: AppTypography.body(c.ink),
              onChanged: (_) {
                if (_fieldError != null || _confirmationReason != null) {
                  setState(() {
                    _fieldError = null;
                    _confirmationReason = null;
                  });
                }
              },
              decoration: InputDecoration(
                hintText: context.l10n.commonOdometerHint,
                hintStyle: AppTypography.body(c.muted),
                filled: true,
                fillColor: c.surface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                  borderSide: BorderSide(
                    color: _fieldError != null
                        ? c.overdue
                        : (_confirmationReason != null ? c.warn : c.line),
                    width: (_fieldError != null || _confirmationReason != null)
                        ? 2
                        : 1.5,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                  borderSide: BorderSide(
                    color: _fieldError != null ? c.overdue : c.accent,
                    width: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              helper,
              style: AppTypography.small(
                _fieldError != null ? c.overdue : c.muted,
              ),
            ),
            if (_confirmationReason != null && enteredKm != null) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.stage,
                  borderRadius: BorderRadius.circular(AppRadii.banner),
                  border: Border.all(color: c.warn, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (context.l10n.localeName == 'en'
                              ? _confirmationMessage
                              : null) ??
                          (_confirmationReason ==
                                  OdometerConfirmationReason.unusualJump
                              ? context.l10n.odometerMuchHigher
                              : context.l10n.odometerLower),
                      style: AppTypography.small(c.ink),
                    ),
                    if (_confirmationLatestKm != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        context.l10n.odometerLastReading(
                          ServiceLogValidator.formatKm(_confirmationLatestKm!),
                        ),
                        style: AppTypography.caption(c.muted),
                      ),
                    ],
                    const SizedBox(height: 10),
                    AppButton(
                      label: context.l10n.odometerYesRight(
                        ServiceLogValidator.formatKm(enteredKm),
                      ),
                      variant: AppButtonVariant.secondary,
                      isLoading: _saving,
                      onPressed: () => _submit(
                        confirmLower:
                            _confirmationReason ==
                            OdometerConfirmationReason.lowerThanLatest,
                        confirmJump:
                            _confirmationReason ==
                            OdometerConfirmationReason.unusualJump,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            Center(
              child: TextButton(
                onPressed: _showWhereToFindHelp,
                child: Text(
                  context.l10n.addWhereFind,
                  style: AppTypography.label(c.accent),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            AppButton(
              label: context.l10n.odometerSaveReading,
              isLoading: _saving,
              shakeTrigger: _shakeTrigger,
              onPressed: () => _submit(),
            ),
          ],
        ),
      ),
    );
  }
}
