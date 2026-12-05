import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/design_system.dart';
import '../../domain/entities/search_query.dart';
import '../cubit/find_mechanic_cubit.dart';
import '../cubit/find_mechanic_state.dart';
import '../widgets/neighbourhood_field.dart';
import '../widgets/radius_selector.dart';
import '../widgets/service_picker_field.dart';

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
            OptionsStatus.loading => const AppLoadingIndicator(
              message: 'Loading services…',
            ),
            OptionsStatus.error => Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: AppErrorBanner(
                message: state.errorMessage ?? 'Could not load services.',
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
                Text('Find a mechanic', style: AppTypography.h1(c.ink)),
                const SizedBox(height: 14),
                Text(
                  'We list mechanics whose skills Nkenten has checked in person.',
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
                const SizedBox(height: AppSpacing.lg),
                Text('Search within', style: AppTypography.label(c.ink)),
                const SizedBox(height: 14),
                RadiusSelector(
                  selectedKm: state.radiusKm,
                  onChanged: context.read<FindMechanicCubit>().selectRadius,
                ),
                const SizedBox(height: 14),
                AppButton(
                  label: 'Search',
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
