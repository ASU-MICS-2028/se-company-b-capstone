import 'package:flutter/foundation.dart';

/// The request a tapped push is about. Requests (mechanic) and My requests
/// (driver) scroll to it and open it, then set this back to null.
final pushFocusRequest = ValueNotifier<int?>(null);
