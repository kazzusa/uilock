import 'package:flutter/cupertino.dart';
import '../theme/app_theme.dart';
import 'ui_kit.dart';

const _letters = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

class DayPicker extends StatelessWidget {
  const DayPicker({super.key, required this.selectedDays, required this.onChanged});

  final Set<int> selectedDays;
  final ValueChanged<Set<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (i) {
        final selected = selectedDays.contains(i);
        return Semantics(
          button: true,
          selected: selected,
          label: TimeText.weekday(i),
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              tick();
              final next = {...selectedDays};
              selected ? next.remove(i) : next.add(i);
              onChanged(next);
            },
            child: SizedBox(
              width: 40,
              height: 48,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 150),
                    style: AppText.title2(
                      context,
                      color: selected ? AppTheme.accent : AppColors.onPanel,
                    ).copyWith(fontWeight: selected ? FontWeight.w600 : FontWeight.w400),
                    child: Text(_letters[i]),
                  ),
                  const SizedBox(height: 4),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? AppTheme.accent : const Color(0x00000000),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

class DayLetters extends StatelessWidget {
  const DayLetters({
    super.key,
    required this.days,
    this.fontSize = 13,
    this.offColor = AppColors.textFaint,
  });

  final Set<int> days;
  final double fontSize;
  final Color offColor;

  @override
  Widget build(BuildContext context) {
    final on = AppColors.of(context, AppTheme.accent);
    final off = AppColors.of(context, offColor);
    return Semantics(
      label: TimeText.days(days),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 7; i++)
            Padding(
              padding: EdgeInsets.only(right: i == 6 ? 0 : fontSize * 0.55),
              child: Text(
                _letters[i],
                style: AppText.footnote(context).copyWith(
                  fontSize: fontSize,
                  color: days.contains(i) ? on : off,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
