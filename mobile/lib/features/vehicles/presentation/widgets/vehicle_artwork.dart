import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../app/di/injection.dart';
import '../../../../core/result/result.dart';
import '../../../../l10n/l10n.dart';
import '../../../../core/widgets/design_system.dart';
import '../../domain/entities/vehicle_entity.dart';
import '../../domain/repositories/vehicles_repository.dart';

/// Chooses the bundled illustration asset matching the vehicle vintage.
String vehicleIllustrationAsset(VehicleEntity vehicle) {
  return vehicle.modelYear >= 2018
      ? 'assets/images/car_illustration_silver.png'
      : 'assets/images/car_illustration_sedan.png';
}

/// The car's own photo when it has one (US-19), else the illustration.
///
/// Photos are private, so they're fetched with the driver's token through the
/// repository and kept in memory per vehicle and `photoUpdatedAt`, so a new
/// photo replaces the old one.
class VehicleImage extends StatelessWidget {
  const VehicleImage({super.key, required this.vehicle});

  final VehicleEntity vehicle;

  static final Map<String, Future<Uint8List?>> _cache = {};

  static String _key(VehicleEntity v) => '${v.id}@${v.photoUpdatedAt}';

  Future<Uint8List?> _load() async {
    final result = await sl<VehiclesRepository>().getPhoto(vehicle.id);
    return switch (result) {
      Success(:final value) => value,
      Err() => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final illustration = Image.asset(
      vehicleIllustrationAsset(vehicle),
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => ColoredBox(color: c.card),
    );
    if (!vehicle.hasPhoto) return illustration;
    return FutureBuilder<Uint8List?>(
      future: _cache.putIfAbsent(_key(vehicle), _load),
      builder: (context, snap) {
        final bytes = snap.data;
        if (bytes == null) return illustration; // loading, or it failed
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          semanticLabel: context.l10n.vehiclePhotoOf(vehicle.displayTitle),
          errorBuilder: (_, _, _) => illustration,
        );
      },
    );
  }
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
              VehicleImage(vehicle: vehicle),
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
