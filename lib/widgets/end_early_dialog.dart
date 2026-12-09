import 'dart:async';
import 'package:flutter/cupertino.dart';
import '../theme/app_theme.dart';
import 'ui_kit.dart';

Future<bool> confirmEndEarly(
  BuildContext context, {
  required String sessionName,
  String action = 'End Early',
  String? message,
}) async {
  final result = await showPanelDialog<bool>(
    context,
    title: 'End “$sessionName”?',
    message: '${message ?? 'Your Focus Home Screen will turn off until this session’s next scheduled time.'}'
        '\n\nTake a breath. Is this really worth it?',
    body: _CountdownButtons(action: action),
    actions: (_) => const [],
  );
  return result ?? false;
}

class _CountdownButtons extends StatefulWidget {
  const _CountdownButtons({required this.action});
  final String action;

  @override
  State<_CountdownButtons> createState() => _CountdownButtonsState();
}

class _CountdownButtonsState extends State<_CountdownButtons> {
  static const _seconds = 5;
  int _left = _seconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _left--);
      if (_left <= 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = _left <= 0;
    return Column(
      children: [
        PillButton(
          label: 'Stay Focused',
          expand: true,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        const SizedBox(height: 4),
        TextAction(
          label: ready ? widget.action : '${widget.action} ($_left)',
          color: AppColors.red,
          size: 16,
          onPressed: ready ? () => Navigator.of(context).pop(true) : null,
        ),
      ],
    );
  }
}
