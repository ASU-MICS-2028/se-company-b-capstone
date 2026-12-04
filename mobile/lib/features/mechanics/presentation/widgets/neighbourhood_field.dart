import 'package:flutter/material.dart';

import '../../../../core/widgets/design_system.dart';

/// "Neighbourhood" field from F1, suggesting supported names as the driver types.
/// Free text is allowed: the server answers an unknown name with suggestions (F6).
class NeighbourhoodField extends StatelessWidget {
  const NeighbourhoodField({
    super.key,
    required this.neighbourhoods,
    required this.initialValue,
    required this.onChanged,
  });

  final List<String> neighbourhoods;
  final String initialValue;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Neighbourhood', style: AppTypography.label(c.ink)),
        const SizedBox(height: 6),
        Autocomplete<String>(
          initialValue: TextEditingValue(text: initialValue),
          optionsBuilder: (value) {
            final typed = value.text.trim().toLowerCase();
            if (typed.isEmpty) return const Iterable<String>.empty();
            return neighbourhoods.where((n) => n.toLowerCase().contains(typed));
          },
          onSelected: onChanged,
          fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
              TextField(
                key: const Key('neighbourhood-field'),
                controller: controller,
                focusNode: focusNode,
                onChanged: onChanged,
                onSubmitted: (_) => onSubmitted(),
                textInputAction: TextInputAction.search,
                textCapitalization: TextCapitalization.words,
                style: AppTypography.body(c.ink),
                decoration: const InputDecoration(hintText: 'e.g. Osu'),
              ),
        ),
      ],
    );
  }
}
