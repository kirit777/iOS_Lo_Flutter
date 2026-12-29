import 'dart:typed_data';

class InstalledApp {
  final String name;
  final String packageName;
  final Uint8List? iconBytes;
  final String category;

  const InstalledApp({
    required this.name,
    required this.packageName,
    this.iconBytes,
    required this.category,
  });

  factory InstalledApp.fromMap(Map<dynamic, dynamic> map) {
    final name = (map['name'] as String?) ?? 'App';
    final pkg = (map['packageName'] as String?) ?? '';
    final rawIcon = map['icon'];
    Uint8List? bytes;
    if (rawIcon is Uint8List && rawIcon.isNotEmpty) {
      bytes = rawIcon;
    }
    return InstalledApp(
      name: name,
      packageName: pkg,
      iconBytes: bytes,
      category: _detectCategory(name.toLowerCase(), pkg.toLowerCase()),
    );
  }

  static String _detectCategory(String name, String pkg) {
    if (_matchesAny(name, pkg, ['whatsapp', 'instagram', 'telegram', 'snap', 'facebook', 'twitter', 'x.', 'discord', 'messenger', 'chat', 'linkedin', 'threads', 'signal'])) {
      return 'Social';
    }
    if (_matchesAny(name, pkg, ['youtube', 'netflix', 'spotify', 'music', 'video', 'prime', 'hotstar', 'disney', 'twitch', 'gallery', 'photos', 'camera'])) {
      return 'Entertainment';
    }
    if (_matchesAny(name, pkg, ['game', 'pubg', 'bgmi', 'chess', 'clash', 'ludo', 'minecraft', 'roblox', 'freefire', 'cod'])) {
      return 'Games';
    }
    if (_matchesAny(name, pkg, ['mail', 'gmail', 'docs', 'sheets', 'drive', 'notes', 'calendar', 'office', 'pdf', 'slack', 'meet', 'zoom', 'notion'])) {
      return 'Productivity';
    }
    if (_matchesAny(name, pkg, ['pay', 'bank', 'wallet', 'upi', 'gpay', 'phonepe', 'paytm', 'cred', 'finance', 'crypto'])) {
      return 'Finance';
    }
    return 'Utilities';
  }

  static bool _matchesAny(String name, String pkg, List<String> keywords) {
    for (final k in keywords) {
      if (name.contains(k) || pkg.contains(k)) return true;
    }
    return false;
  }
}
