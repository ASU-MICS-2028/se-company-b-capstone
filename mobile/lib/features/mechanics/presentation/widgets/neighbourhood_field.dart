import 'package:flutter/material.dart';

import '../../../../core/widgets/design_system.dart';
import '../../../../l10n/l10n.dart';

/// context.l10n.mechNeighbourhood field from F1, suggesting supported names as the driver types.
/// When we don't cover the name, it shows the F6 message and suggestion chips.
class NeighbourhoodField extends StatefulWidget {
  const NeighbourhoodField({
    super.key,
    required this.neighbourhoods,
    required this.value,
    required this.onChanged,
    this.unknownName,
    this.suggestions = const [],
  });

  final List<String> neighbourhoods;
  final String value;
  final ValueChanged<String> onChanged;

  /// F6: the name we don't cover yet.
  final String? unknownName;
  final List<String> suggestions;

  /// At most this many chips, so the row stays readable.
  static const maxChips = 6;

  @override
  State<NeighbourhoodField> createState() => _NeighbourhoodFieldState();
}

class _NeighbourhoodFieldState extends State<NeighbourhoodField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );
  final FocusNode _focusNode = FocusNode();

  @override
  void didUpdateWidget(NeighbourhoodField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A tapped suggestion changes the value from outside: show it in the box.
    if (widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final unknown = widget.unknownName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.mechNeighbourhood, style: AppTypography.label(c.ink)),
        const SizedBox(height: 6),
        RawAutocomplete<String>(
          textEditingController: _controller,
          focusNode: _focusNode,
          optionsBuilder: (value) {
            final typed = value.text.trim().toLowerCase();
            if (typed.isEmpty) return const Iterable<String>.empty();
            return widget.neighbourhoods.where(
              (n) =>
                  n.toLowerCase().contains(typed) && n.toLowerCase() != typed,
            );
          },
          onSelected: widget.onChanged,
          fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
              TextField(
                key: const Key('neighbourhood-field'),
                controller: controller,
                focusNode: focusNode,
                onChanged: widget.onChanged,
                onSubmitted: (_) => onSubmitted(),
                textInputAction: TextInputAction.search,
                textCapitalization: TextCapitalization.words,
                style: AppTypography.body(c.ink),
                decoration: InputDecoration(
                  hintText: context.l10n.mechNeighbourhoodHint,
                  errorText: unknown == null
                      ? null
                      : context.l10n.mechUnknownNeighbourhood(unknown),
                  errorMaxLines: 3,
                ),
              ),
          optionsViewBuilder: (context, onSelected, options) => Align(
            alignment: Alignment.topLeft,
            child: Material(
              color: c.surface,
              elevation: 4,
              borderRadius: BorderRadius.circular(AppRadii.field),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxHeight: 240,
                  maxWidth: 320,
                ),
                child: ListView(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  children: [
                    for (final option in options)
                      ListTile(
                        title: Text(option, style: AppTypography.body(c.ink)),
                        onTap: () => onSelected(option),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (unknown != null && widget.suggestions.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final name in widget.suggestions.take(
                NeighbourhoodField.maxChips,
              ))
                ActionChip(
                  label: Text(name, style: AppTypography.label(c.ink)),
                  backgroundColor: c.surface,
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.sm,
                  ),
                  onPressed: () => widget.onChanged(name),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
