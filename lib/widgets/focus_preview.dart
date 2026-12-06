import 'package:flutter/cupertino.dart';
import '../models/schedule.dart';
import '../theme/app_theme.dart';
import 'app_icon.dart';
import 'wallpaper.dart';

class FocusPreview extends StatelessWidget {
  const FocusPreview({super.key, required this.session, this.width = 150});

  final Schedule session;
  final double width;

  @override
  Widget build(BuildContext context) {
    final height = width * 2.07;
    final s = width / 410;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final radius = BorderRadius.circular(width * 0.11);

    return Semantics(
      label: 'Preview of the Focus Home Screen',
      excludeSemantics: true,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: radius,
          color: AppColors.box,
          boxShadow: const [
            BoxShadow(color: Color(0x33000000), blurRadius: 14, offset: Offset(0, 4)),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              WallpaperView(path: session.wallpaperPath, decodeWidth: (width * dpr).round()),
              const ColoredBox(color: Color(0x26000000)),
              Column(
                children: [
                  SizedBox(height: 120 * s),
                  Text(
                    TimeText.format(context, session.start.hour, session.start.minute),
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 72 * s,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 6 * s,
                      color: CupertinoColors.white,
                      height: 1,
                    ),
                  ),
                  SizedBox(height: 14 * s),
                  Text(
                    TimeText.days(session.days),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 17 * s,
                      color: CupertinoColors.white,
                    ),
                  ),
                  SizedBox(height: 110 * s),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final app in session.shortcutApps)
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 26 * s),
                          child: AppIcon(app: app, size: 58 * s),
                        ),
                    ],
                  ),
                  const Spacer(),
                  Padding(
                    padding: EdgeInsets.fromLTRB(34 * s, 0, 34 * s, 36 * s),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Icon(CupertinoIcons.gear, size: 44 * s, color: CupertinoColors.white),
                        Container(
                          width: 110 * s,
                          height: 44 * s,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppTheme.accent,
                            borderRadius: BorderRadius.circular(22 * s),
                          ),
                          child: Text(
                            'Menu',
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 16 * s,
                              color: CupertinoColors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
