import 'package:flutter/material.dart';

import '../../../../core/widgets/design_system.dart';
import '../../domain/entities/vehicle_entity.dart';

/// Chooses the bundled illustration asset matching the vehicle vintage.
String vehicleIllustrationAsset(VehicleEntity vehicle) {
  return vehicle.modelYear >= 2018
      ? 'assets/images/car_illustration_silver.png'
      : 'assets/images/car_illustration_sedan.png';
}

/// Hero car card used on B2/B3 (Garage home) and B5/B6 (Car details).
class VehicleHeroCard extends StatelessWidget {
  const VehicleHeroCard({
    super.key,
    required this.vehicle,
    required this.subtitle,
    this.badgeIcon,
    this.badgeIconColor,
    this.badgeLabel,
    this.onTap,
    this.height = 196,
  });

  final VehicleEntity vehicle;
  final String subtitle;
  final IconData? badgeIcon;
  final Color? badgeIconColor;
  final String? badgeLabel;
  final VoidCallback? onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.card,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                vehicleIllustrationAsset(vehicle),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => ColoredBox(color: c.card),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.38, 1.0],
                    colors: [
                      Color(0x00121A1C),
                      Color(0xD9121A1C),
                    ],
                  ),
                ),
              ),
              if (badgeLabel != null)
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (badgeIcon != null) ...[
                          Icon(
                            badgeIcon,
                            size: 14,
                            color: badgeIconColor ?? c.ink,
                          ),
                          const SizedBox(width: 5),
                        ],
                        Text(
                          badgeLabel!,
                          style: AppTypography.caption(c.ink),
                        ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      vehicle.displayTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.h1(Colors.white),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.small(
                        Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Circular symbol badge (`!!`, `!`, `✓`, `?`) matching Figma B2/B3/B4/C7.
class StatusSymbolCircle extends StatelessWidget {
  const StatusSymbolCircle({
    super.key,
    required this.backgroundColor,
    required this.foregroundColor,
    this.symbol,
    this.icon,
    this.size = 40,
  });

  final Color backgroundColor;
  final Color foregroundColor;
  final String? symbol;
  final IconData? icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: icon != null
          ? Icon(icon, size: size * 0.48, color: foregroundColor)
          : Text(
              symbol ?? '?',
              style: AppTypography.label(foregroundColor).copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
    );
  }
}
