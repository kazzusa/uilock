import 'package:flutter/cupertino.dart';
import '../models/app_info.dart';
import '../services/android_bridge.dart';
import '../services/app_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_kit.dart';
import 'sessions_screen.dart';

class FocusMenuScreen extends StatefulWidget {
  const FocusMenuScreen({super.key});

  @override
  State<FocusMenuScreen> createState() => _FocusMenuScreenState();
}

class _Row {
  final String? letter;
  final AppInfo? app;
  const _Row.header(this.letter) : app = null;
  const _Row.app(this.app) : letter = null;
}

class _FocusMenuScreenState extends State<FocusMenuScreen> {
  static const _headerHeight = 52.0;
  static const _itemHeight = 40.0;

  final _scroll = ScrollController();
  final _repo = AppRepository.instance;
  String _query = '';
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _repo.refresh().catchError((_) {
      if (mounted && !_repo.hasLoaded) setState(() => _failed = true);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  static String _letterOf(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '#';
    final first = String.fromCharCode(trimmed.runes.first).toUpperCase();
    return RegExp(r'^[A-Z]$').hasMatch(first) ? first : '#';
  }

  ({List<_Row> rows, Map<String, double> offsets}) _build(List<AppInfo> apps) {
    final q = _query.toLowerCase();
    final byLetter = <String, List<AppInfo>>{};
    for (final app in apps) {
      if (q.isNotEmpty && !app.appName.toLowerCase().contains(q)) continue;
      byLetter.putIfAbsent(_letterOf(app.appName), () => []).add(app);
    }
    final letters = byLetter.keys.toList()
      ..sort((a, b) {
        if (a == '#') return 1;
        if (b == '#') return -1;
        return a.compareTo(b);
      });

    final rows = <_Row>[];
    final offsets = <String, double>{};
    var offset = 0.0;
    for (final letter in letters) {
      offsets[letter] = offset;
      rows.add(_Row.header(letter));
      offset += _headerHeight;
      for (final app in byLetter[letter]!) {
        rows.add(_Row.app(app));
        offset += _itemHeight;
      }
    }
    return (rows: rows, offsets: offsets);
  }

  Future<void> _open(AppInfo app) async {
    if (app.isSelf) {
      Navigator.of(context).pushReplacement(
        CupertinoPageRoute(builder: (_) => const SessionsScreen()),
      );
      return;
    }
    final opened = await AndroidBridge.launchApp(app.packageName);
    if (!opened && mounted) {
      await showMessage(context, 'Couldn’t Open ${app.appName}', 'It may have been uninstalled.');
    }
  }

  void _jumpTo(String letter, Map<String, double> offsets) {
    final target = offsets[letter];
    if (target == null || !_scroll.hasClients) return;
    final max = _scroll.position.maxScrollExtent;
    _scroll.jumpTo(target.clamp(0, max));
    tick();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.bar,
      child: Column(
        children: [
          const TopBar(title: 'Menu'),
          Expanded(
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  Expanded(
                    child: ValueListenableBuilder<List<AppInfo>>(
                      valueListenable: _repo.apps,
                      builder: (context, apps, _) {
                        if (apps.isEmpty) {
                          return Center(
                            child: _failed
                                ? Text('Couldn’t load your apps.', style: AppText.subheadline(context))
                                : const CupertinoActivityIndicator(),
                          );
                        }
                        final data = _build(apps);
                        if (data.rows.isEmpty) {
                          return Center(child: Text('No results', style: AppText.title3(context)));
                        }
                        return Stack(
                          children: [
                            ListView.builder(
                              controller: _scroll,
                              padding: const EdgeInsets.only(left: 36, right: 44, bottom: 12),
                              itemCount: data.rows.length,
                              itemExtentBuilder: (i, _) =>
                                  data.rows[i].letter != null ? _headerHeight : _itemHeight,
                              itemBuilder: (context, i) {
                                final row = data.rows[i];
                                if (row.letter != null) return _Header(row.letter!);
                                return _AppRow(app: row.app!, onTap: () => _open(row.app!));
                              },
                            ),
                            if (_query.isEmpty)
                              Positioned(
                                right: 0,
                                top: 0,
                                bottom: 0,
                                child: _IndexBar(
                                  letters: data.offsets.keys.toList(),
                                  onLetter: (l) => _jumpTo(l, data.offsets),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(28, 8, 28, 20),
                    child: SearchPill(
                      onChanged: (q) {
                        setState(() => _query = q.trim());
                        if (_scroll.hasClients) _scroll.jumpTo(0);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.letter);
  final String letter;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(letter, style: AppText.callout(context, color: AppColors.textFaint)),
      ),
    );
  }
}

class _AppRow extends StatelessWidget {
  const _AppRow({required this.app, required this.onTap});
  final AppInfo app;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          app.appName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.body(context),
        ),
      ),
    );
  }
}

class _IndexBar extends StatefulWidget {
  const _IndexBar({required this.letters, required this.onLetter});

  final List<String> letters;
  final ValueChanged<String> onLetter;

  @override
  State<_IndexBar> createState() => _IndexBarState();
}

class _IndexBarState extends State<_IndexBar> {
  String? _active;

  void _hit(double dy, double slot) {
    final letters = widget.letters;
    if (letters.isEmpty) return;
    final i = (dy / slot).floor().clamp(0, letters.length - 1);
    final letter = letters[i];
    if (letter != _active) {
      setState(() => _active = letter);
      widget.onLetter(letter);
    }
  }

  void _end() => setState(() => _active = null);

  @override
  Widget build(BuildContext context) {
    final letters = widget.letters;
    final dim = AppColors.of(context, AppColors.textDim);
    final bright = AppColors.of(context, AppColors.text);
    return LayoutBuilder(
      builder: (context, constraints) {
        final slot = letters.isEmpty ? 20.0 : (constraints.maxHeight / letters.length).clamp(8.0, 20.0);
        return Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 56,
                child: _active == null
                    ? null
                    : Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(color: AppTheme.accent, shape: BoxShape.circle),
                        child: Text(_active!, style: AppText.title2(context, color: CupertinoColors.white)),
                      ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _hit(d.localPosition.dy, slot),
                onTapUp: (_) => _end(),
                onVerticalDragUpdate: (d) => _hit(d.localPosition.dy, slot),
                onVerticalDragEnd: (_) => _end(),
                onVerticalDragCancel: _end,
                child: SizedBox(
                  width: 32,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final l in letters)
                        SizedBox(
                          height: slot,
                          child: Center(
                            child: Container(
                              width: l == _active ? 6 : 3,
                              height: l == _active ? 6 : 3,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: l == _active ? bright : dim,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
