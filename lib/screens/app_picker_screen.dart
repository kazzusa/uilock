import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import '../models/app_info.dart';
import '../models/schedule.dart';
import '../services/app_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/ui_kit.dart';

class AppPickerScreen extends StatefulWidget {
  const AppPickerScreen({super.key, required this.initial});

  final List<AppInfo> initial;

  @override
  State<AppPickerScreen> createState() => _AppPickerScreenState();
}

class _AppPickerScreenState extends State<AppPickerScreen> {
  late final List<AppInfo> _chosen = [...widget.initial];
  final _repo = AppRepository.instance;
  String _query = '';
  String? _error;

  static const _max = Schedule.maxShortcuts;

  @override
  void initState() {
    super.initState();
    _repo.refresh().catchError((_) {
      if (mounted) setState(() => _error = 'Couldn’t load your apps.');
    });
  }

  void _toggle(AppInfo app) {
    setState(() {
      if (_chosen.contains(app)) {
        _chosen.remove(app);
        tick();
      } else if (_chosen.length < _max) {
        _chosen.add(app);
        tick();
      } else {
        HapticFeedback.heavyImpact();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background,
      child: Column(
        children: [
          const TopBar(title: 'Choose Apps'),
          Expanded(
            child: ValueListenableBuilder<List<AppInfo>>(
              valueListenable: _repo.apps,
              builder: (context, apps, _) {
                final shown = _query.isEmpty
                    ? apps
                    : apps.where((a) => a.appName.toLowerCase().contains(_query)).toList();
                return CustomScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                      sliver: SliverToBoxAdapter(
                        child: Panel(
                          child: Column(
                            children: [
                              const PanelTitle('Choose 3 Apps\n(Shortcut)'),
                              const SizedBox(height: 14),
                              _ChosenSlots(chosen: _chosen, onRemove: _toggle),
                              const SizedBox(height: 4),
                              Text(
                                '${_chosen.length} of $_max chosen · tap one to remove it',
                                style: AppText.footnote(context, color: AppColors.onPanelDim),
                              ),
                              const SizedBox(height: 14),
                              SearchPill(
                                color: AppColors.field,
                                textColor: AppColors.text,
                                onChanged: (q) => setState(() => _query = q.trim().toLowerCase()),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (apps.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: _error != null
                              ? Text(_error!, style: AppText.subheadline(context))
                              : const CupertinoActivityIndicator(),
                        ),
                      )
                    else if (shown.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(child: Text('No results', style: AppText.title3(context))),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                        sliver: SliverGrid.builder(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisExtent: 98,
                          ),
                          itemCount: shown.length,
                          itemBuilder: (context, i) {
                            final app = shown[i];
                            final selected = _chosen.contains(app);
                            return _GridApp(
                              app: app,
                              selected: selected,
                              dimmed: !selected && _chosen.length >= _max,
                              onTap: () => _toggle(app),
                            );
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          Container(
            color: AppColors.of(context, AppColors.bar),
            padding: EdgeInsets.fromLTRB(20, 6, 20, bottom + 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                TextAction(
                  label: 'Cancel',
                  color: AppColors.red,
                  onPressed: () => Navigator.of(context).pop(),
                ),
                TextAction(
                  label: 'Done',
                  color: AppColors.text,
                  bold: true,
                  onPressed: () => Navigator.of(context).pop(_chosen),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChosenSlots extends StatelessWidget {
  const _ChosenSlots({required this.chosen, required this.onRemove});

  final List<AppInfo> chosen;
  final ValueChanged<AppInfo> onRemove;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(Schedule.maxShortcuts, (i) {
        if (i < chosen.length) {
          final app = chosen[i];
          return LabeledAppIcon(
            app: app,
            size: 56,
            labelColor: AppColors.onPanel,
            onTap: () => onRemove(app),
          );
        }
        return SizedBox(
          width: 76,
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(color: AppColors.box, shape: BoxShape.circle),
              ),
              const SizedBox(height: 6),
              Text(' ', style: AppText.caption(context)),
            ],
          ),
        );
      }),
    );
  }
}

class _GridApp extends StatelessWidget {
  const _GridApp({
    required this.app,
    required this.selected,
    required this.dimmed,
    required this.onTap,
  });

  final AppInfo app;
  final bool selected;
  final bool dimmed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: app.appName,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Opacity(
          opacity: dimmed ? 0.4 : 1,
          child: Column(
            children: [
              const SizedBox(height: 6),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? AppTheme.accent : const Color(0x00000000),
                        width: 2.5,
                      ),
                    ),
                    child: AppIcon(app: app, size: 52),
                  ),
                  if (selected)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: AppTheme.accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.of(context, AppColors.background), width: 2),
                        ),
                        child: const Icon(CupertinoIcons.checkmark, size: 12, color: CupertinoColors.white),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  app.appName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppText.caption(context, color: AppColors.text).copyWith(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
