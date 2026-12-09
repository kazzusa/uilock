import 'dart:io';
import 'dart:math';
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

class WallpaperStore {
  WallpaperStore._();

  static final _picker = ImagePicker();

  static Future<Directory> _dir(String uid) async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/wallpapers/$uid');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<String?> pick(String uid) async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1440,
      maxHeight: 3200,
      imageQuality: 88,
      requestFullMetadata: false,
    );
    if (picked == null) return null;

    final dir = await _dir(uid);
    final name = 'wp_${clock.now().millisecondsSinceEpoch}_${Random.secure().nextInt(1 << 32)}.jpg';
    final copy = await File(picked.path).copy('${dir.path}/$name');
    try {
      await File(picked.path).delete();
    } catch (_) {}
    return copy.path;
  }

  static Future<void> delete(String? path) async {
    if (path == null || !path.contains('/wallpapers/')) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (e) {
      if (kDebugMode) debugPrint('Could not delete wallpaper: $e');
    }
  }

  static Future<void> cleanUp(String uid, Iterable<String?> inUse) async {
    try {
      final keep = inUse.whereType<String>().toSet();
      await for (final entity in (await _dir(uid)).list()) {
        if (entity is File && !keep.contains(entity.path)) await entity.delete();
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Wallpaper clean-up skipped: $e');
    }
  }

  static Future<String?> moveTo(String? path, String uid) async {
    if (path == null) return null;
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      final dir = await _dir(uid);
      final moved = await file.rename('${dir.path}/${path.split('/').last}');
      return moved.path;
    } catch (_) {
      return path;
    }
  }
}
