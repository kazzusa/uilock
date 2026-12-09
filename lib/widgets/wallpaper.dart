import 'dart:io';
import 'package:flutter/cupertino.dart';

class WallpaperView extends StatelessWidget {
  const WallpaperView({super.key, required this.path, this.decodeWidth});
  final String? path;
  final int? decodeWidth;

  static const defaultGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF2B2A5E), Color(0xFF15142E), Color(0xFF07070F)],
    stops: [0, 0.55, 1],
  );

  @override
  Widget build(BuildContext context) {
    final p = path;
    const fallback = DecoratedBox(decoration: BoxDecoration(gradient: defaultGradient));
    if (p == null) return fallback;

    final width = decodeWidth ??
        (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context)).round();
    return Image.file(
      File(p),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      cacheWidth: width,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}
