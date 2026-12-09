// user sign-in model (need firebase)

class AppUser {
  final String uid;
  final String? email;
  final String? displayName;
  final String authProvider;

  const AppUser({
    required this.uid,
    required this.authProvider,
    this.email,
    this.displayName,
  });

  static const guest = AppUser(uid: 'guest', authProvider: 'guest');

  bool get isGuest => authProvider == 'guest';

  String get initials {
    final source = (displayName?.trim().isNotEmpty ?? false) ? displayName! : (email ?? '');
    final parts = source.split(RegExp(r'[\s@._-]+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    if (displayName?.trim().isNotEmpty ?? false) {
      return parts.take(2).map((p) => p[0].toUpperCase()).join();
    }
    return parts.first[0].toUpperCase();
  }
}
