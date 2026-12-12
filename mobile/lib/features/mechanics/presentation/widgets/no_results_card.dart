import 'package:flutter/material.dart';

import '../../../../core/widgets/design_system.dart';

/// The empty-result card from F4 and F5: search icon, title, one line.
class NoResultsCard extends StatelessWidget {
  const NoResultsCard({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.banner),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: c.stage, shape: BoxShape.circle),
            child: Icon(Icons.search, size: 20, color: c.muted),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTypography.h2(c.ink),
          ),
          const SizedBox(height: 10),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppTypography.small(c.muted),
          ),
        ],
      ),
    );
  }
}
