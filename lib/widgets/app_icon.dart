import 'dart:typed_data';
import 'package:flutter/cupertino.dart';
import '../models/app_info.dart';
import '../services/app_repository.dart';
import '../theme/app_theme.dart';

class AppIcon extends StatefulWidget {
  const AppIcon({super.key, required this.app, this.size = 60});

  final AppInfo app;
  final double size;

  @override
  State<AppIcon> createState() => _AppIconState();
}

class _AppIconState extends State<AppIcon> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(AppIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.app.packageName != widget.app.packageName) _load();
  }

  void _load() {
    final pkg = widget.app.packageName;
    _bytes = IconCache.instance.peek(pkg);
    if (_bytes != null) return;
    IconCache.instance.get(pkg).then((bytes) {
      if (mounted && bytes != null && widget.app.packageName == pkg) {
        setState(() => _bytes = bytes);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final pixels = (size * MediaQuery.devicePixelRatioOf(context)).round();
    final bytes = _bytes;

    return RepaintBoundary(
      child: ClipOval(
        child: SizedBox(
          width: size,
          height: size,
          child: bytes == null
              ? ColoredBox(
                  color: AppColors.of(context, AppColors.field),
                )
              : Image.memory(
                  bytes,
                  width: size,
                  height: size,
                  cacheWidth: pixels,
                  cacheHeight: pixels,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.medium,
                ),
        ),
      ),
    );
  }
}

class LabeledAppIcon extends StatelessWidget {
  const LabeledAppIcon({
    super.key,
    required this.app,
    this.size = 60,
    this.onTap,
    this.labelColor,
  });

  final AppInfo app;
  final double size;
  final VoidCallback? onTap;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: 'Open ${app.appName}',
      excludeSemantics: true,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
        pressedOpacity: 0.6,
        onPressed: onTap,
        child: SizedBox(
          width: size + 20,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(app: app, size: size),
              const SizedBox(height: 6),
              Text(
                app.appName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppText.caption(context, color: labelColor ?? AppColors.text)
                    .copyWith(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
