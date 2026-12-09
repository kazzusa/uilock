import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

abstract class KeyValueStore {
  Object? read(String key);
  Future<void> write(String key, Object? value);
  Future<void> delete(String key);
}

class HiveStorageService implements KeyValueStore {
  HiveStorageService._();
  static final instance = HiveStorageService._();

  static const _boxName = 'uilock';
  static const _keyName = 'uilock_hive_key';

  static const _secure = FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: true),
  );

  Box<String>? _box;

  Future<void> init() async {
    if (_box != null) return;
    await Hive.initFlutter();
    final cipher = HiveAesCipher(await _loadOrCreateKey());
    try {
      _box = await Hive.openBox<String>(_boxName, encryptionCipher: cipher);
    } catch (e) {
      if (kDebugMode) debugPrint('Hive box could not be opened, resetting: $e');
      await Hive.deleteBoxFromDisk(_boxName);
      _box = await Hive.openBox<String>(_boxName, encryptionCipher: cipher);
    }
  }

  Future<List<int>> _loadOrCreateKey() async {
    final saved = await _secure.read(key: _keyName);
    if (saved != null) {
      try {
        final bytes = base64Url.decode(saved);
        if (bytes.length == 32) return bytes;
      } catch (_) {
      }
    }
    final key = Hive.generateSecureKey();
    await _secure.write(key: _keyName, value: base64UrlEncode(key));
    return key;
  }

  Box<String> get _requireBox {
    final box = _box;
    if (box == null) throw StateError('HiveStorageService.init() was not called');
    return box;
  }

  @override
  Object? read(String key) {
    final raw = _requireBox.get(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String key, Object? value) =>
      _requireBox.put(key, jsonEncode(value));

  @override
  Future<void> delete(String key) => _requireBox.delete(key);
}
