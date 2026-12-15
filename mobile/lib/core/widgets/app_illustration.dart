import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Spot illustrations for empty, error and success states (Figma
/// "Illustrations · Storyset"). Storyset's free licence asks for credit;
/// see assets/images/illustrations/CREDITS.md.
enum AppIllustration {
  /// A7 · Account created.
  accountCreated('account_created', 220, 220),

  /// B1 · Garage, empty.
  garageEmpty('garage_empty', 180, 180),

  /// D6 · Service logged.
  serviceLogged('service_logged', 220, 220),

  /// F4 · No results.
  noResults('no_results', 180, 180),

  /// F9 · Profile not available.
  profileUnavailable('profile_unavailable', 180, 180),

  /// G2 · Something went wrong.
  somethingWrong('something_wrong', 180, 180),

  /// G4x · Deletion requested.
  deletionRequested('deletion_requested', 220, 220),

  /// G9 · Offline.
  offline('offline', 180, 180),

  /// M7 · No requests (mechanic app).
  noRequests('no_requests', 225, 150);

  const AppIllustration(this._file, this.width, this.height);

  final String _file;
  final double width;
  final double height;

  String get asset => 'assets/images/illustrations/$_file.svg';
}

/// Draws an [AppIllustration] at its Figma size, or scaled to [width].
/// Decorative: the text next to it carries the meaning.
class AppIllustrationView extends StatelessWidget {
  const AppIllustrationView(this.illustration, {super.key, this.width});

  final AppIllustration illustration;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final w = width ?? illustration.width;
    return SvgPicture.asset(
      illustration.asset,
      width: w,
      height: w * illustration.height / illustration.width,
      excludeFromSemantics: true,
    );
  }
}
