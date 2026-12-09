import 'package:flutter/cupertino.dart';

class AppTheme {
  AppTheme._();

  static const fontFamily = 'Outfit';

  static const accent = Color(0xFF5A5ABE);
  static const accentPink = Color(0xFFD2246A);

  static CupertinoThemeData build({Brightness? brightness}) {
    TextStyle outfit(double size, {FontWeight weight = FontWeight.w400, Color? color}) =>
        TextStyle(
          fontFamily: fontFamily,
          fontSize: size,
          fontWeight: weight,
          color: color ?? AppColors.text,
          letterSpacing: 0,
          decoration: TextDecoration.none,
        );

    return CupertinoThemeData(
      brightness: brightness,
      primaryColor: accent,
      scaffoldBackgroundColor: AppColors.background,
      barBackgroundColor: AppColors.bar,
      textTheme: CupertinoTextThemeData(
        primaryColor: accent,
        textStyle: outfit(16),
        actionTextStyle: outfit(16, color: accent),
        actionSmallTextStyle: outfit(14, color: accent),
        navTitleTextStyle: outfit(18, weight: FontWeight.w500),
        navLargeTitleTextStyle: outfit(30, weight: FontWeight.w500),
        navActionTextStyle: outfit(16, color: accent),
        tabLabelTextStyle: outfit(11),
        pickerTextStyle: outfit(21, color: AppColors.onPanel),
        dateTimePickerTextStyle: outfit(21, color: AppColors.onPanel),
      ),
    );
  }
}

class AppColors {
  AppColors._();

  static Color of(BuildContext context, Color color) =>
      CupertinoDynamicColor.resolve(color, context);

  static const background = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFF1F1F4),
    darkColor: Color(0xFF212121),
  );

  static const loginBackground = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFFFFF),
    darkColor: Color(0xFF050505),
  );

  static const bar = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFFFFF),
    darkColor: Color(0xFF141414),
  );

  static const card = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFFFFF),
    darkColor: Color(0xFF141414),
  );

  static const panel = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFFFFF),
    darkColor: Color(0xFFD9D9D9),
  );

  static const onPanel = Color(0xFF141414);
  static const onPanelDim = Color(0xFF5E5E5E);

  static const box = Color(0xFF303030);
  static const onBox = Color(0xFFFFFFFF);

  static const field = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFE8E8EC),
    darkColor: Color(0xFF464646),
  );

  static const button = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFEDEDF0),
    darkColor: Color(0xFF343434),
  );

  static const chip = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFE2E2EC),
    darkColor: Color(0xFFD9D9D9),
  );

  static const text = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF141414),
    darkColor: Color(0xFFFFFFFF),
  );

  static const textDim = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF6B6B70),
    darkColor: Color(0xFF8A8A8A),
  );

  static const textFaint = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFAEAEB4),
    darkColor: Color(0xFF4E4E4E),
  );

  static const divider = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFE4E4E8),
    darkColor: Color(0xFF262626),
  );

  static const green = Color(0xFF5ABE70);

  static const red = Color(0xFFE53935);
}

class AppText {
  AppText._();

  static TextStyle _style(
    BuildContext context,
    double size,
    FontWeight weight, {
    Color color = AppColors.text,
    double? height,
    double spacing = 0,
  }) {
    return TextStyle(
      fontFamily: AppTheme.fontFamily,
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: spacing,
      color: CupertinoDynamicColor.resolve(color, context),
      decoration: TextDecoration.none,
    );
  }

  static TextStyle largeTitle(BuildContext c) => _style(c, 30, FontWeight.w500);
  static TextStyle title1(BuildContext c) => _style(c, 26, FontWeight.w500);
  static TextStyle title2(BuildContext c, {Color color = AppColors.text}) =>
      _style(c, 22, FontWeight.w400, color: color);
  static TextStyle title3(BuildContext c, {Color color = AppColors.text}) =>
      _style(c, 19, FontWeight.w400, color: color);
  static TextStyle headline(BuildContext c, {Color color = AppColors.text}) =>
      _style(c, 17, FontWeight.w500, color: color);
  static TextStyle body(BuildContext c, {Color color = AppColors.text}) =>
      _style(c, 16, FontWeight.w400, color: color);
  static TextStyle callout(BuildContext c, {Color color = AppColors.text}) =>
      _style(c, 15, FontWeight.w400, color: color);
  static TextStyle subheadline(BuildContext c, {Color color = AppColors.textDim}) =>
      _style(c, 14, FontWeight.w400, color: color);
  static TextStyle footnote(BuildContext c, {Color color = AppColors.textDim}) =>
      _style(c, 13, FontWeight.w400, color: color);
  static TextStyle caption(BuildContext c, {Color color = AppColors.textDim}) =>
      _style(c, 11, FontWeight.w400, color: color);

  static TextStyle bigTime(BuildContext c, {Color color = AppColors.text, double size = 26}) =>
      _style(c, size, FontWeight.w300, color: color, height: 1.1, spacing: size * 0.08);
}

// formats time following the users phone
class TimeText {
  TimeText._();

  static String format(BuildContext context, int hour, int minute) {
    final use24 = MediaQuery.alwaysUse24HourFormatOf(context);
    final mm = minute.toString().padLeft(2, '0');
    if (use24) return '${hour.toString().padLeft(2, '0')}:$mm';
    final h = hour % 12 == 0 ? 12 : hour % 12;
    return '$h:$mm ${hour < 12 ? 'AM' : 'PM'}';
  }

  static const _short = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  static const _long = [
    'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday',
  ];
  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  static String days(Set<int> days) {
    if (days.isEmpty) return 'Never';
    if (days.length == 7) return 'Every Day';
    if (days.length == 5 && !days.contains(0) && !days.contains(6)) return 'Weekdays';
    if (days.length == 2 && days.contains(0) && days.contains(6)) return 'Weekends';
    if (days.length == 1) return 'Every ${_long[days.first]}';
    final ordered = [1, 2, 3, 4, 5, 6, 0].where(days.contains);
    return ordered.map((d) => _short[d]).join(', ');
  }

  static String weekday(int day) => _long[day];

  static String longDate(DateTime d) =>
      '${_long[d.weekday % 7]}, ${d.day}${_ordinal(d.day)} ${_months[d.month - 1]}';

  static String _ordinal(int day) {
    if (day >= 11 && day <= 13) return 'th';
    return switch (day % 10) { 1 => 'st', 2 => 'nd', 3 => 'rd', _ => 'th' };
  }
}
