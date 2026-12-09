import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/app_info.dart';
import 'android_bridge.dart';

class AppRepository {
  AppRepository._();
  static final instance = AppRepository._();

  final apps = ValueNotifier<List<AppInfo>>(const []);
  bool _loadedOnce = false;
  Future<void>? _loading;

  bool get hasLoaded => _loadedOnce;

  Future<void> refresh() {
    return _loading ??= _load().whenComplete(() => _loading = null);
  }

  Future<void> _load() async {
    final list = await AndroidBridge.getInstalledApps();
    list.sort((a, b) => a.appName.toLowerCase().compareTo(b.appName.toLowerCase()));
    apps.value = List.unmodifiable(list);
    _loadedOnce = true;
  }
}

class IconCache {
  IconCache._();
  static final instance = IconCache._();

  static const pixelSize = 180;
  static const _maxIcons = 200;

  final _icons = <String, Uint8List>{};
  final _waiting = <String, Completer<Uint8List?>>{};
  Timer? _batchTimer;
  bool _fetching = false;

  Uint8List? peek(String packageName) {
    final icon = _icons.remove(packageName);
    if (icon != null) _icons[packageName] = icon;
    return icon;
  }

  Future<Uint8List?> get(String packageName) {
    final cached = peek(packageName);
    if (cached != null) return SynchronousFuture(cached);
    final completer = _waiting.putIfAbsent(packageName, Completer.new);
    _batchTimer ??= Timer(const Duration(milliseconds: 16), _fetch);
    return completer.future;
  }

  Future<void> _fetch() async {
    _batchTimer = null;
    if (_fetching || _waiting.isEmpty) return;
    _fetching = true;
    final batch = _waiting.keys.take(30).toList();
    final icons = await AndroidBridge.getAppIcons(batch, size: pixelSize);
    for (final pkg in batch) {
      final icon = icons[pkg];
      if (icon != null) {
        _icons[pkg] = icon;
        if (_icons.length > _maxIcons) _icons.remove(_icons.keys.first);
      }
      _waiting.remove(pkg)?.complete(icon);
    }
    _fetching = false;
    if (_waiting.isNotEmpty) _batchTimer ??= Timer(Duration.zero, _fetch);
  }
}
