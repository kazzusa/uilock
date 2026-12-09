import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

void tick() => HapticFeedback.selectionClick();

class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = AppTheme.accent,
    this.foreground = CupertinoColors.white,
    this.loading = false,
    this.leading,
    this.expand = false,
    this.height = 44,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final Color foreground;
  final bool loading;
  final Widget? leading;

  final bool expand;
  final double height;

  @override
  Widget build(BuildContext context) {
    final fill = AppColors.of(context, color);
    final fg = AppColors.of(context, foreground);
    final enabled = onPressed != null && !loading;

    final content = loading
        ? CupertinoActivityIndicator(color: fg)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 8)],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.callout(context, color: fg),
                ),
              ),
            ],
          );

    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onPressed : null,
        child: _Pressable(
          enabled: enabled,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 150),
            opacity: onPressed == null ? 0.45 : 1,
            child: Container(
              height: height,
              width: expand ? double.infinity : null,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(height / 2),
              ),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

class _Pressable extends StatefulWidget {
  const _Pressable({required this.child, required this.enabled});
  final Widget child;
  final bool enabled;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (widget.enabled && v != _down) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 90),
        opacity: _down ? 0.6 : 1,
        child: widget.child,
      ),
    );
  }
}

class TextAction extends StatelessWidget {
  const TextAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = AppColors.onPanel,
    this.size = 19,
    this.bold = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final double size;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context, color);
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: _Pressable(
          enabled: onPressed != null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text(
              label,
              style: AppText.body(context, color: onPressed == null ? c.withValues(alpha: 0.35) : c)
                  .copyWith(fontSize: size, fontWeight: bold ? FontWeight.w500 : FontWeight.w400),
            ),
          ),
        ),
      ),
    );
  }
}

class TopBar extends StatelessWidget {
  const TopBar({
    super.key,
    this.title = '',
    this.brand = false,
    this.showBack,
    this.onBack,
    this.trailing,
    this.color = AppColors.bar,
  });

  final String title;
  final bool brand;

  final bool? showBack;
  final VoidCallback? onBack;
  final Widget? trailing;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final back = showBack ?? (ModalRoute.of(context)?.canPop ?? false);
    final top = MediaQuery.paddingOf(context).top;

    return Container(
      color: AppColors.of(context, color),
      padding: EdgeInsets.only(top: top),
      height: top + 64,
      child: Row(
        children: [
          if (back)
            Semantics(
              button: true,
              label: 'Back',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onBack ?? () => Navigator.of(context).maybePop(),
                child: SizedBox(
                  width: 56,
                  height: 64,
                  child: Icon(
                    CupertinoIcons.chevron_left,
                    size: 24,
                    color: AppColors.of(context, AppColors.text),
                  ),
                ),
              ),
            )
          else
            const SizedBox(width: 28),
          Expanded(
            child: Text(
              brand ? 'UILock' : title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: brand
                  ? AppText.title2(context, color: AppTheme.accent)
                  : AppText.title2(context),
            ),
          ),
          ?trailing,
          const SizedBox(width: 12),
        ],
      ),
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(18, 20, 18, 20),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.of(context, AppColors.panel),
        borderRadius: BorderRadius.circular(26),
      ),
      child: DefaultTextStyle(
        style: AppText.body(context, color: AppColors.onPanel),
        child: child,
      ),
    );
  }
}

class PanelTitle extends StatelessWidget {
  const PanelTitle(this.text, {super.key, this.align = TextAlign.center});
  final String text;
  final TextAlign align;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: Text(
          text,
          textAlign: align,
          style: AppText.title3(context, color: AppColors.onPanel),
        ),
      );
}

class TimeBox extends StatelessWidget {
  const TimeBox({
    super.key,
    required this.label,
    required this.time,
    this.onTap,
    this.active = false,
    this.width = 116,
  });

  final String label;
  final String time;
  final VoidCallback? onTap;

  final bool active;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: '$label $time',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: AppText.footnote(context, color: AppColors.onPanel)),
            const SizedBox(height: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: width,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.box,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: active ? AppTheme.accent : AppColors.box,
                  width: 2,
                ),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(time, style: AppText.bigTime(context, color: AppColors.onBox, size: 22)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SearchPill extends StatelessWidget {
  const SearchPill({
    super.key,
    required this.onChanged,
    this.hint = 'Search...',
    this.color = AppColors.field,
    this.textColor = AppColors.text,
  });

  final ValueChanged<String> onChanged;
  final String hint;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return CupertinoTextField(
      onChanged: onChanged,
      placeholder: hint,
      textInputAction: TextInputAction.search,
      autocorrect: false,
      clearButtonMode: OverlayVisibilityMode.editing,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
      style: AppText.body(context, color: textColor),
      placeholderStyle: AppText.body(context, color: AppColors.textDim),
      cursorColor: AppTheme.accent,
      decoration: BoxDecoration(
        color: AppColors.of(context, color),
        borderRadius: BorderRadius.circular(26),
      ),
    );
  }
}

class FieldPill extends StatelessWidget {
  const FieldPill({
    super.key,
    required this.controller,
    required this.hint,
    this.onChanged,
    this.onSubmitted,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.maxLength,
    this.capitalization = TextCapitalization.none,
    this.color = AppColors.field,
    this.textColor = AppColors.text,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final int? maxLength;
  final TextCapitalization capitalization;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return CupertinoTextField(
      controller: controller,
      placeholder: hint,
      obscureText: obscure,
      autocorrect: false,
      enableSuggestions: !obscure,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      maxLength: maxLength,
      textCapitalization: capitalization,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      style: AppText.body(context, color: textColor),
      placeholderStyle: AppText.body(context, color: AppColors.textDim),
      cursorColor: AppTheme.accent,
      decoration: BoxDecoration(
        color: AppColors.of(context, color),
        borderRadius: BorderRadius.circular(26),
      ),
    );
  }
}

class RoundButton extends StatelessWidget {
  const RoundButton({
    super.key,
    required this.child,
    required this.onPressed,
    required this.semanticLabel,
    this.size = 64,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPressed,
        child: _Pressable(
          enabled: onPressed != null,
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.of(context, AppColors.chip),
              shape: BoxShape.circle,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class PlusMark extends StatelessWidget {
  const PlusMark({super.key, this.size = 34, this.color = AppTheme.accent});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final bar = size * 0.24;
    Widget line(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(bar / 2)),
        );
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [line(size, bar), line(bar, size)],
      ),
    );
  }
}

class MenuMark extends StatelessWidget {
  const MenuMark({super.key, this.width = 40, this.color = AppTheme.accent});
  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final h = width * 0.22;
    Widget bar() => Container(
          width: width,
          height: h,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(h / 2)),
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [bar(), SizedBox(height: h * 0.45), bar(), SizedBox(height: h * 0.45), bar()],
    );
  }
}

class ChipItem<T> {
  const ChipItem(this.label, this.value, {this.destructive = false});
  final String label;
  final T value;
  final bool destructive;
}

Future<T?> showChipMenu<T>(
  BuildContext context, {
  required List<ChipItem<T>> items,
  required double bottom,
  double? left,
  double? right,
  String? title,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close menu',
    barrierColor: const Color(0x66000000),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (context, _, _) => Stack(
      children: [
        Positioned(
          left: left,
          right: right,
          bottom: bottom,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: right != null ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (title != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12, left: 4, right: 4),
                  child: Text(title, style: AppText.footnote(context, color: CupertinoColors.white)),
                ),
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PillButton(
                    label: item.label,
                    height: 40,
                    color: AppColors.chip,
                    foreground: item.destructive ? AppColors.red : AppTheme.accent,
                    onPressed: () => Navigator.of(context).pop(item.value),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(curved),
          child: child,
        ),
      );
    },
  );
}

Future<T?> showPanelDialog<T>(
  BuildContext context, {
  required String title,
  String? message,
  Widget? body,
  required List<Widget> Function(BuildContext dialogContext) actions,
  bool dismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    barrierLabel: 'Close',
    barrierColor: const Color(0x99000000),
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (dialogContext, _, _) => SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Panel(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PanelTitle(title),
                  if (message != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: AppText.callout(context, color: AppColors.onPanelDim),
                    ),
                  ],
                  if (body != null) ...[const SizedBox(height: 14), body],
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: actions(dialogContext),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(curved), child: child),
      );
    },
  );
}

Future<void> showMessage(BuildContext context, String title, String message) {
  return showPanelDialog<void>(
    context,
    title: title,
    message: message,
    actions: (c) => [
      TextAction(label: 'OK', bold: true, onPressed: () => Navigator.of(c).pop()),
    ],
  );
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  bool destructive = false,
}) async {
  final result = await showPanelDialog<bool>(
    context,
    title: title,
    message: message,
    actions: (c) => [
      TextAction(
        label: 'Cancel',
        color: destructive ? AppColors.onPanel : AppColors.red,
        onPressed: () => Navigator.of(c).pop(false),
      ),
      TextAction(
        label: action,
        bold: true,
        color: destructive ? AppColors.red : AppColors.onPanel,
        onPressed: () => Navigator.of(c).pop(true),
      ),
    ],
  );
  return result ?? false;
}

Future<T?> showChoices<T>(
  BuildContext context, {
  required String title,
  required List<ChipItem<T>> choices,
}) {
  return showPanelDialog<T>(
    context,
    title: title,
    body: Column(
      children: [
        for (final c in choices)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PillButton(
              label: c.label,
              expand: true,
              color: c.destructive ? AppColors.box : AppTheme.accent,
              onPressed: () => Navigator.of(context, rootNavigator: true).pop(c.value),
            ),
          ),
      ],
    ),
    actions: (c) => [
      TextAction(label: 'Cancel', color: AppColors.red, onPressed: () => Navigator.of(c).pop()),
    ],
  );
}

class DarkCard extends StatelessWidget {
  const DarkCard({super.key, required this.child, this.padding = EdgeInsets.zero, this.onTap});

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.of(context, AppColors.card),
        borderRadius: BorderRadius.circular(14),
      ),
      child: child,
    );
    if (onTap == null) return card;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: _Pressable(enabled: true, child: card),
    );
  }
}

class GroupLabel extends StatelessWidget {
  const GroupLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 22, 6, 8),
        child: Text(text, style: AppText.subheadline(context)),
      );
}

class PillSwitch<T> extends StatelessWidget {
  const PillSwitch({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.trackColor = AppColors.button,
  });

  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.of(context, trackColor),
        borderRadius: BorderRadius.circular(23),
      ),
      child: Row(
        children: [
          for (final entry in options.entries)
            Expanded(
              child: Semantics(
                button: true,
                selected: entry.key == value,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    tick();
                    onChanged(entry.key);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: entry.key == value ? AppTheme.accent : const Color(0x00000000),
                      borderRadius: BorderRadius.circular(19),
                    ),
                    child: Text(
                      entry.value,
                      style: AppText.callout(
                        context,
                        color: entry.key == value ? CupertinoColors.white : AppColors.textDim,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class CardGroup extends StatelessWidget {
  const CardGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final line = AppColors.of(context, AppColors.divider);
    return DarkCard(
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Container(height: 1, margin: const EdgeInsets.only(left: 56), color: line),
            children[i],
          ],
        ],
      ),
    );
  }
}

class SettingRow extends StatelessWidget {
  const SettingRow({
    super.key,
    required this.title,
    this.icon,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
    this.titleColor = AppColors.text,
    this.chevron = false,
  });

  final IconData? icon;
  final String title;
  final String? subtitle;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color titleColor;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: EdgeInsets.fromLTRB(icon == null ? 18 : 0, 12, 14, 12),
      child: Row(
        children: [
          if (icon != null)
            SizedBox(width: 56, child: Icon(icon, size: 22, color: AppTheme.accent)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.body(context, color: titleColor)),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: AppText.footnote(context)),
                ],
              ],
            ),
          ),
          if (value != null)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(value!, style: AppText.callout(context, color: AppColors.textDim)),
            ),
          if (trailing != null) Padding(padding: const EdgeInsets.only(left: 8), child: trailing),
          if (chevron)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Icon(CupertinoIcons.chevron_right, size: 16, color: AppColors.of(context, AppColors.textDim)),
            ),
        ],
      ),
    );
    if (onTap == null) return row;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: _Pressable(enabled: true, child: row),
      ),
    );
  }
}
