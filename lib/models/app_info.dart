// app info for app launcher/shortcuts

class AppInfo {
  final String appName;
  final String packageName;

  final bool isSelf;

  const AppInfo({
    required this.appName,
    required this.packageName,
    this.isSelf = false,
  });

  factory AppInfo.fromMap(Map<dynamic, dynamic> map) {
    return AppInfo(
      appName: (map['name'] as String?) ?? '',
      packageName: (map['packageName'] as String?) ?? '',
      isSelf: (map['isSelf'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': appName,
        'packageName': packageName,
        'isSelf': isSelf,
      };

  @override
  bool operator ==(Object other) =>
      other is AppInfo && other.packageName == packageName;

  @override
  int get hashCode => packageName.hashCode;
}
