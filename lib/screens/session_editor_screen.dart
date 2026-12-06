import 'package:clock/clock.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show listEquals, setEquals;
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/services.dart';
import '../app_scope.dart';
import '../models/app_info.dart';
import '../models/schedule.dart';
import '../services/schedule_manager.dart';
import '../services/session_checker.dart';
import '../services/session_conflict.dart';
import '../services/wallpaper_store.dart';
import '../theme/app_theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/day_picker.dart';
import '../widgets/end_early_dialog.dart';
import '../widgets/focus_preview.dart';
import '../widgets/ui_kit.dart';
import 'app_picker_screen.dart';
import 'session_detail_screen.dart' show deleteSessionWithCheck;

enum EditorSection { top, time, apps }

Future<void> showSessionEditor(
  BuildContext context, {
  Schedule? existing,
  EditorSection section = EditorSection.top,
}) {
  return Navigator.of(context).push<void>(
    CupertinoPageRoute(
      builder: (_) => SessionEditorScreen(existing: existing, section: section),
    ),
  );
}

class SessionEditorScreen extends StatefulWidget {
  const SessionEditorScreen({super.key, this.existing, this.section = EditorSection.top});

  final Schedule? existing;
  final EditorSection section;

  @override
  State<SessionEditorScreen> createState() => _SessionEditorScreenState();
}

enum _Picker { none, start, end }

class _SessionEditorScreenState extends State<SessionEditorScreen> {
  late final TextEditingController _name;
  late TimeOfDay _start;
  late TimeOfDay _end;
  late Set<int> _days;
  late List<AppInfo> _apps;
  String? _wallpaper;
  late final String? _originalWallpaper;

  _Picker _open = _Picker.none;
  List<Schedule> _conflicts = const [];
  bool _saving = false;

  final _timeKey = GlobalKey();
  final _appsKey = GlobalKey();

  bool get _isNew => widget.existing == null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    if (e != null) {
      _start = e.start;
      _end = e.end;
      _days = {...e.days};
      _apps = [...e.shortcutApps];
    } else {
      final next = clock.now().add(const Duration(hours: 1));
      _start = TimeOfDay(hour: next.hour, minute: 0);
      _end = TimeOfDay(hour: (next.hour + 2) % 24, minute: 0);
      _days = {1, 2, 3, 4, 5};
      _apps = [];
    }
    _wallpaper = e?.wallpaperPath;
    _originalWallpaper = e?.wallpaperPath;

    final key = switch (widget.section) {
      EditorSection.time => _timeKey,
      EditorSection.apps => _appsKey,
      EditorSection.top => null,
    };
    if (key != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = key.currentContext;
        if (c != null) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 300));
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _sameTimes => _start.hour == _end.hour && _start.minute == _end.minute;

  bool get _canSave =>
      _name.text.trim().isNotEmpty && _days.isNotEmpty && !_sameTimes && !_saving;

  bool get _hasChanges {
    final e = widget.existing;
    if (e == null) {
      return _name.text.trim().isNotEmpty || _apps.isNotEmpty || _wallpaper != null;
    }
    return e.name != _name.text.trim() ||
        e.startMinutes != _start.hour * 60 + _start.minute ||
        e.endMinutes != _end.hour * 60 + _end.minute ||
        !setEquals(e.days, _days) ||
        !listEquals(e.shortcutApps, _apps) ||
        e.wallpaperPath != _wallpaper;
  }

  Schedule _build() {
    final e = widget.existing;
    if (e == null) {
      return Schedule(
        id: ScheduleManager.newId(),
        name: _name.text.trim(),
        start: _start,
        end: _end,
        days: {..._days},
        shortcutApps: [..._apps],
        wallpaperPath: _wallpaper,
      );
    }
    return e.copyWith(
      name: _name.text.trim(),
      start: _start,
      end: _end,
      days: {..._days},
      shortcutApps: [..._apps],
      wallpaperPath: _wallpaper,
      clearWallpaper: _wallpaper == null,
    );
  }

  void _clearConflicts() => _conflicts = const [];

  Future<void> _close() async {
    if (_wallpaper != _originalWallpaper) await WallpaperStore.delete(_wallpaper);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _cancel() async {
    FocusScope.of(context).unfocus();
    if (_hasChanges) {
      final discard = await confirm(
        context,
        title: 'Discard changes?',
        message: 'What you changed on this page will be lost.',
        action: 'Discard',
        destructive: true,
      );
      if (!discard) return;
    }
    await _close();
  }

  Future<void> _save() async {
    if (!_canSave) return;
    FocusScope.of(context).unfocus();
    final manager = AppScope.of(context).schedules;
    final candidate = _build();

    final conflicts = SessionConflict.find(
      start: candidate.start,
      end: candidate.end,
      days: candidate.days,
      existing: manager.schedules,
      ignore: widget.existing,
    );
    if (conflicts.isNotEmpty) {
      HapticFeedback.heavyImpact();
      setState(() => _conflicts = conflicts);
      final c = _timeKey.currentContext;
      if (c != null) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 300));
      return;
    }

    final e = widget.existing;
    final now = clock.now();
    if (e != null &&
        SessionChecker.isActive(e, now) &&
        !SessionChecker.isActive(candidate.copyWith(clearSkip: true), now)) {
      final ok = await confirmEndEarly(
        context,
        sessionName: e.name,
        action: 'Save',
        message: 'With these changes the session running now will end.',
      );
      if (!ok) return;
    }

    setState(() => _saving = true);
    if (_isNew) {
      await manager.addSchedule(candidate);
    } else {
      await manager.updateSchedule(candidate);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final e = widget.existing;
    if (e == null) return;
    final before = AppScope.of(context).schedules.byId(e.id);
    await deleteSessionWithCheck(context, e);
    if (!mounted) return;
    if (before != null && AppScope.of(context).schedules.byId(e.id) == null) {
      await _close();
    }
  }

  Future<void> _chooseApps() async {
    FocusScope.of(context).unfocus();
    final chosen = await Navigator.of(context).push<List<AppInfo>>(
      CupertinoPageRoute(builder: (_) => AppPickerScreen(initial: _apps)),
    );
    if (chosen != null && mounted) setState(() => _apps = chosen);
  }

  Future<void> _chooseWallpaper() async {
    FocusScope.of(context).unfocus();
    final uid = AppScope.of(context).schedules.uid ?? 'guest';
    final action = await showChoices<String>(
      context,
      title: 'Wallpaper',
      choices: [
        const ChipItem('Choose Photo', 'pick'),
        if (_wallpaper != null) const ChipItem('Use Default Wallpaper', 'default', destructive: true),
      ],
    );
    if (action == null) return;

    String? next;
    if (action == 'pick') {
      try {
        next = await WallpaperStore.pick(uid);
      } catch (_) {
        if (mounted) await showMessage(context, 'Couldn’t Open Photos', 'Please try again.');
        return;
      }
      if (next == null) return;
    }
    if (_wallpaper != _originalWallpaper) await WallpaperStore.delete(_wallpaper);
    if (mounted) setState(() => _wallpaper = next);
  }

  String _fmt(TimeOfDay t) => TimeText.format(context, t.hour, t.minute);

  String get _durationText {
    final s = _start.hour * 60 + _start.minute;
    final e = _end.hour * 60 + _end.minute;
    if (s == e) return 'Start and end can’t be the same time.';
    final length = e > s ? e - s : e + 1440 - s;
    final h = length ~/ 60;
    final m = length % 60;
    final parts = [if (h > 0) '$h hr', if (m > 0) '$m min'].join(' ');
    return e > s ? 'Lasts $parts.' : 'Lasts $parts, ending the next day.';
  }

  void _togglePicker(_Picker p) => setState(() {
        FocusScope.of(context).unfocus();
        _open = _open == p ? _Picker.none : p;
      });

  @override
  Widget build(BuildContext context) {
    final preview = Schedule(
      id: 'preview',
      name: _name.text,
      start: _start,
      end: _end,
      days: _days,
      shortcutApps: _apps,
      wallpaperPath: _wallpaper,
    );

    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: CupertinoPageScaffold(
        backgroundColor: AppColors.background,
        child: Column(
          children: [
            TopBar(
              title: _isNew ? 'Add new schedule' : 'Edit schedule',
              showBack: true,
              onBack: _cancel,
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                children: [
                  Panel(
                    padding: const EdgeInsets.all(14),
                    child: FieldPill(
                      controller: _name,
                      hint: 'Schedule name, e.g. Study',
                      color: AppColors.box,
                      textColor: AppColors.onBox,
                      maxLength: Schedule.maxNameLength,
                      capitalization: TextCapitalization.sentences,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Panel(
                    key: _timeKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            TimeBox(
                              label: 'Time Start',
                              time: _fmt(_start),
                              active: _open == _Picker.start,
                              onTap: () => _togglePicker(_Picker.start),
                            ),
                            TimeBox(
                              label: 'Time End',
                              time: _fmt(_end),
                              active: _open == _Picker.end,
                              onTap: () => _togglePicker(_Picker.end),
                            ),
                          ],
                        ),
                        if (_open != _Picker.none)
                          _TimeWheel(
                            key: ValueKey(_open),
                            value: _open == _Picker.start ? _start : _end,
                            onChanged: (t) => setState(() {
                              if (_open == _Picker.start) {
                                _start = t;
                              } else {
                                _end = t;
                              }
                              _clearConflicts();
                            }),
                          ),
                        const SizedBox(height: 10),
                        Center(
                          child: Text(
                            _durationText,
                            style: AppText.footnote(
                              context,
                              color: _sameTimes ? AppColors.red : AppColors.onPanelDim,
                            ),
                          ),
                        ),
                        if (_conflicts.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            'This overlaps with:',
                            style: AppText.footnote(context, color: AppColors.red)
                                .copyWith(fontWeight: FontWeight.w600),
                          ),
                          for (final c in _conflicts)
                            Text(
                              '${c.name}: ${_fmt(c.start)} – ${_fmt(c.end)}, ${TimeText.days(c.days)}',
                              style: AppText.footnote(context, color: AppColors.red),
                            ),
                        ],
                        const SizedBox(height: 16),
                        Text('Repeat', style: AppText.footnote(context, color: AppColors.onPanel)),
                        const SizedBox(height: 4),
                        DayPicker(
                          selectedDays: _days,
                          onChanged: (d) => setState(() {
                            _days = d;
                            _clearConflicts();
                          }),
                        ),
                        Center(
                          child: Text(
                            _days.isEmpty ? 'Choose at least one day.' : TimeText.days(_days),
                            style: AppText.footnote(
                              context,
                              color: _days.isEmpty ? AppColors.red : AppColors.onPanelDim,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  Panel(
                    key: _appsKey,
                    child: Column(
                      children: [
                        const PanelTitle('Choose 3 Apps (Shortcut)'),
                        const SizedBox(height: 16),
                        _AppSlots(apps: _apps, onTap: _chooseApps),
                        const SizedBox(height: 20),
                        const PanelTitle('Wallpaper'),
                        const SizedBox(height: 12),
                        Semantics(
                          button: true,
                          label: 'Change wallpaper',
                          child: GestureDetector(
                            onTap: _chooseWallpaper,
                            child: FocusPreview(session: preview, width: 156),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tap the preview to change the wallpaper.',
                          style: AppText.footnote(context, color: AppColors.onPanelDim),
                        ),
                      ],
                    ),
                  ),

                  if (!_isNew)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Center(
                        child: TextAction(
                          label: 'Delete Schedule',
                          color: AppColors.red,
                          size: 16,
                          onPressed: _delete,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Container(
              color: AppColors.of(context, AppColors.bar),
              padding: EdgeInsets.fromLTRB(20, 6, 20, MediaQuery.paddingOf(context).bottom + 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  TextAction(label: 'Cancel', color: AppColors.red, onPressed: _cancel),
                  TextAction(
                    label: 'Save',
                    color: AppColors.text,
                    bold: true,
                    onPressed: _canSave ? _save : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppSlots extends StatelessWidget {
  const _AppSlots({required this.apps, required this.onTap});
  final List<AppInfo> apps;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Choose apps, ${apps.length} of ${Schedule.maxShortcuts} chosen',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(Schedule.maxShortcuts, (i) {
            if (i < apps.length) {
              return LabeledAppIcon(app: apps[i], size: 56, labelColor: AppColors.onPanel, onTap: onTap);
            }
            return SizedBox(
              width: 76,
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: AppColors.box, shape: BoxShape.circle),
                    child: const PlusMark(size: 20, color: Color(0xFF9A9A9A)),
                  ),
                  const SizedBox(height: 6),
                  Text('Add', style: AppText.caption(context, color: AppColors.onPanelDim).copyWith(fontSize: 12)),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _TimeWheel extends StatelessWidget {
  const _TimeWheel({super.key, required this.value, required this.onChanged});

  final TimeOfDay value;
  final ValueChanged<TimeOfDay> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SizedBox(
        height: 180,
        child: CupertinoTheme(
          data: CupertinoTheme.of(context).copyWith(brightness: Brightness.light),
          child: CupertinoDatePicker(
            mode: CupertinoDatePickerMode.time,
            use24hFormat: MediaQuery.alwaysUse24HourFormatOf(context),
            initialDateTime: DateTime(2000, 1, 1, value.hour, value.minute),
            onDateTimeChanged: (d) => onChanged(TimeOfDay(hour: d.hour, minute: d.minute)),
          ),
        ),
      ),
    );
  }
}
