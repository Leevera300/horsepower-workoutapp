import 'package:material_ui/material_ui.dart';

/// Reports a failed action and tells the user. Take [messenger] before the
/// first await: the caller may be gone by the time of the failure.
void reportFailure(
  Object error,
  StackTrace stack,
  ScaffoldMessengerState messenger,
  String message,
) {
  FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
  messenger.showSnackBar(SnackBar(content: Text(message)));
}
