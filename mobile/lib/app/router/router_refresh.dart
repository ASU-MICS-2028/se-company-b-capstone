import 'dart:async';

import 'package:flutter/foundation.dart';

/// Adapts a broadcast [Stream] (such as `SessionCubit.stream`) to a [Listenable]
/// for `GoRouter.refreshListenable`.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
