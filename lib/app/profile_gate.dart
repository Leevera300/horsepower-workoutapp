import 'package:flutter_riverpod/flutter_riverpod.dart';

final hasProfileProvider = NotifierProvider<ProfileGate, bool>(ProfileGate.new);

class ProfileGate extends Notifier<bool> {
  @override
  bool build() => false;

  // shortcut: in-memory only, lost on restart; #12/#13 replace with the drift profile repository.
  void complete() => state = true;
}
