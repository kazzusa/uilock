import 'package:flutter/widgets.dart';
import 'android_bridge.dart';

class PermissionsService with WidgetsBindingObserver {
  final state = ValueNotifier<PermissionState>(const PermissionState());

  void start() {
    WidgetsBinding.instance.addObserver(this);
    refresh();
  }

  void stop() => WidgetsBinding.instance.removeObserver(this);

  Future<void> refresh() async {
    state.value = await AndroidBridge.getPermissions();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }
}
