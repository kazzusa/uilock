/// One installed app that can be opened from the Menu.
/// Named after the AppInfo class in the project report (appName, packageName).
/// The icon is left out, because the Menu is text-only.
class AppInfo {
  final String appName;
  final String packageName;

  /// True for UILock itself.
  final bool isSelf;

  const AppInfo({
    required this.appName,
    required this.packageName,
    this.isSelf = false,
  });

  /// Builds an AppInfo from the map that the Kotlin code sends.
  factory AppInfo.fromMap(Map<dynamic, dynamic> map) {
    return AppInfo(
      appName: (map['name'] as String?) ?? '',
      packageName: (map['packageName'] as String?) ?? '',
      isSelf: (map['isSelf'] as bool?) ?? false,
    );
  }
}