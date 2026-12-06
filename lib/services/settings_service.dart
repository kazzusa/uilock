import 'package:flutter/cupertino.dart';
import 'hive_storage_service.dart';

enum AppearanceMode { system, light, dark }

class SettingsService extends ChangeNotifier {
  SettingsService(this._storage);

  final KeyValueStore _storage;
  static const _key = 'settings';

  int _warningMinutes = 5;
  AppearanceMode _appearance = AppearanceMode.system;
  bool _onboardingDone = false;
  bool _guest = false;

  int get warningMinutes => _warningMinutes;
  AppearanceMode get appearance => _appearance;
  bool get onboardingDone => _onboardingDone;

  bool get guest => _guest;

  static const warningChoices = [0, 1, 5, 10, 15, 30];

  void load() {
    final data = _storage.read(_key);
    if (data is! Map) return;
    final w = data['warningMinutes'];
    if (w is int && warningChoices.contains(w)) _warningMinutes = w;
    final a = data['appearance'];
    _appearance = AppearanceMode.values.firstWhere(
      (m) => m.name == a,
      orElse: () => AppearanceMode.system,
    );
    _onboardingDone = data['onboardingDone'] == true;
    _guest = data['guest'] == true;
  }

  Future<void> _save() async {
    notifyListeners();
    await _storage.write(_key, {
      'warningMinutes': _warningMinutes,
      'appearance': _appearance.name,
      'onboardingDone': _onboardingDone,
      'guest': _guest,
    });
  }

  Future<void> setWarningMinutes(int minutes) {
    _warningMinutes = minutes;
    return _save();
  }

  Future<void> setAppearance(AppearanceMode mode) {
    _appearance = mode;
    return _save();
  }

  Future<void> setOnboardingDone(bool done) {
    _onboardingDone = done;
    return _save();
  }

  Future<void> setGuest(bool guest) {
    _guest = guest;
    return _save();
  }

  Brightness? get brightness => switch (_appearance) {
        AppearanceMode.system => null,
        AppearanceMode.light => Brightness.light,
        AppearanceMode.dark => Brightness.dark,
      };
}
