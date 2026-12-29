class IosNotificationItem {
  final String key;
  final String packageName;
  final String appName;
  final String title;
  final String text;
  final DateTime timestamp;
  final bool isClearable;

  const IosNotificationItem({
    required this.key,
    required this.packageName,
    required this.appName,
    required this.title,
    required this.text,
    required this.timestamp,
    required this.isClearable,
  });

  factory IosNotificationItem.fromMap(Map<dynamic, dynamic> map) {
    final ts = (map['timestamp'] as int?) ?? DateTime.now().millisecondsSinceEpoch;
    return IosNotificationItem(
      key: (map['key'] as String?) ?? '',
      packageName: (map['packageName'] as String?) ?? '',
      appName: (map['appName'] as String?) ?? 'App',
      title: (map['title'] as String?) ?? '',
      text: (map['text'] as String?) ?? '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(ts),
      isClearable: (map['isClearable'] as bool?) ?? true,
    );
  }
}
