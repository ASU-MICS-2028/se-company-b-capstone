import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/design_system.dart';
import '../../domain/entities/search_query.dart';
import '../cubit/find_mechanic_cubit.dart';
import '../cubit/find_mechanic_state.dart';
import '../widgets/location_consent_sheet.dart';
import '../widgets/neighbourhood_field.dart';
import '../widgets/radius_selector.dart';
import '../widgets/service_picker_field.dart';
import '../../../../l10n/failure_messages.dart';
import '../../../../l10n/l10n.dart';

/// F1 · Find a mechanic (US-08).
class FindMechanicPage extends StatelessWidget {
  const FindMechanicPage({super.key, required this.onSearch});

  /// Called with the finished query and the service label for the results header.
  final void Function(SearchQuery query, String serviceLabel) onSearch;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<FindMechanicCubit, FindMechanicState>(
          builder: (context, state) => switch (state.optionsStatus) {
            OptionsStatus.loading => AppLoadingIndicator(
              message: context.l10n.mechLoadingServices,
            ),
            OptionsStatus.error => Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: AppErrorBanner(
                message: state.error == null
                    ? context.l10n.mechServicesLoadError
                    : failureMessage(context.l10n, state.error!),
                onRetry: () => context.read<FindMechanicCubit>().load(),
              ),
            ),
            OptionsStatus.ready => ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.xxl,
                AppSpacing.xl,
                AppSpacing.xl,
              ),
              children: [
                Text(
                  context.l10n.findAMechanic,
                  style: AppTypography.h1(c.ink),
                ),
                const SizedBox(height: 14),
                Text(
                  context.l10n.mechWeList,
                  style: AppTypography.small(c.muted),
                ),
                const SizedBox(height: 14),
                ServicePickerField(
                  services: state.services,
                  selected: state.selectedService,
                  onSelected: context.read<FindMechanicCubit>().selectService,
                ),
                const SizedBox(height: 14),
                NeighbourhoodField(
                  neighbourhoods: state.neighbourhoods,
                  value: state.neighbourhood,
                  onChanged: context.read<FindMechanicCubit>().setNeighbourhood,
                  unknownName: state.unknownNeighbourhood,
                  suggestions: state.neighbourhoodSuggestions,
                ),
                if (context.read<FindMechanicCubit>().offersLocation)
                  _UseMyLocation(state: state, onSearch: onSearch),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  context.l10n.mechSearchWithin,
                  style: AppTypography.label(c.ink),
                ),
                const SizedBox(height: 14),
                RadiusSelector(
                  selectedKm: state.radiusKm,
                  onChanged: context.read<FindMechanicCubit>().selectRadius,
                ),
                const SizedBox(height: 14),
                AppButton(
                  label: context.l10n.mechSearch,
                  onPressed: state.query == null
                      ? null
                      : () {
                          final query = context
                              .read<FindMechanicCubit>()
                              .submit();
                          if (query != null) {
                            onSearch(query, state.selectedService!.label);
                          }
                        },
                ),
              ],
            ),
          },
        ),
      ),
    );
  }
}

/// "Use my location instead" (F1) → F2 consent sheet → the phone's own
/// permission prompt. Nothing location-related happens before the tap.
class _UseMyLocation extends StatelessWidget {
  const _UseMyLocation({required this.state, required this.onSearch});

  final FindMechanicState state;
  final void Function(SearchQuery query, String serviceLabel) onSearch;

  Future<void> _start(BuildContext context) async {
    final cubit = context.read<FindMechanicCubit>();
    final label = state.selectedService!.label;
    if (!await showLocationConsentSheet(context)) return;
    final query = await cubit.useMyLocation();
    if (query != null) onSearch(query, label);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final failure = state.locationFailure;
    final message = failure == null
        ? null
        : failureMessage(context.l10n, failure);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          onPressed: state.canUseLocation ? () => _start(context) : null,
          icon: Icon(Icons.my_location, size: 18, color: c.accent),
          label: Text(
            state.locating
                ? context.l10n.mechFindingLocation
                : context.l10n.mechUseMyLocationInstead,
            style: AppTypography.label(
              state.canUseLocation ? c.accent : c.muted,
            ),
          ),
        ),
        if (message != null)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.location_off_outlined, size: 16, color: c.warn),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(message, style: AppTypography.caption(c.ink)),
              ),
            ],
          ),
      ],
    );
  }
}
