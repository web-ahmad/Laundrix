import 'package:flutter_riverpod/flutter_riverpod.dart';

// Simulates network connectivity state for UI demonstration.
// True = Online, False = Offline
final connectivityProvider = StateNotifierProvider<ConnectivityNotifier, bool>((ref) {
  return ConnectivityNotifier();
});

class ConnectivityNotifier extends StateNotifier<bool> {
  ConnectivityNotifier() : super(true);

  void toggleConnection() {
    state = !state;
  }
  
  void setOnline() {
    state = true;
  }
  
  void setOffline() {
    state = false;
  }
}
