import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/widgets/design_system.dart';
import '../../../../l10n/failure_messages.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/entities/service_request.dart';
import '../../domain/mechanic_display.dart';
import '../cubit/request_service_cubit.dart';
import '../cubit/request_service_state.dart';

/// F11 · Confirm request (#216), over the dimmed profile or results.
///
/// Needs a [RequestServiceCubit] above [context]. Returns true once the
/// request is sent, so the caller can open F12. Errors stay in the sheet.
Future<bool> showRequestServiceSheet(
  BuildContext context, {
  required ServiceRequest request,
  required String serviceLabel,
  required String name,
}) async {
  final cubit = context.read<RequestServiceCubit>()..reset();
  final c = context.colors;
  final sent = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: c.surface,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) => BlocProvider.value(
      value: cubit,
      child: BlocConsumer<RequestServiceCubit, RequestServiceState>(
        listener: (context, state) {
          if (state is RequestServiceSent) Navigator.of(sheetContext).pop(true);
        },
        builder: (context, state) {
          final l10n = context.l10n;
          final sending = state is RequestServiceSending;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                0,
                AppSpacing.xl,
                AppSpacing.xxl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.mechRequestTitle(_lowerFirst(serviceLabel)),
                    style: AppTypography.h2(c.ink),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    l10n.mechRequestBody(displayName(name)),
                    style: AppTypography.small(c.muted),
                  ),
                  if (state case RequestServiceFailed(:final failure)) ...[
                    const SizedBox(height: AppSpacing.md),
                    AppErrorBanner(
                      message: requestFailureMessage(l10n, failure),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: l10n.mechSendRequest,
                    isLoading: sending,
                    onPressed: sending ? null : () => cubit.send(request),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    label: l10n.commonNotNow,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => Navigator.of(sheetContext).pop(false),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
  return sent ?? false;
}

/// "Brake inspection and repair" reads "Request brake inspection and repair?".
String _lowerFirst(String s) =>
    s.isEmpty ? s : s[0].toLowerCase() + s.substring(1);

/// The two 409s and the daily cap (429) get the driver's own wording in every language; the rest
/// (offline included) use the app's usual messages.
String requestFailureMessage(AppLocalizations l10n, Failure failure) =>
    switch (failure.code) {
      'request_pending' => l10n.mechRequestPending,
      'listing_paused' => l10n.mechRequestPaused,
      'daily_limit' => l10n.mechRequestDailyLimit,
      _ => failureMessage(l10n, failure),
    };
