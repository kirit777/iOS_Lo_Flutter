import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/services/native_launcher_service.dart';

class LauncherNote {
  final String id;
  final String title;
  final String body;
  final int updatedAt;

  const LauncherNote({
    required this.id,
    required this.title,
    required this.body,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'updatedAt': updatedAt,
      };

  factory LauncherNote.fromJson(Map<String, dynamic> m) => LauncherNote(
        id: (m['id'] as String?) ?? '',
        title: (m['title'] as String?) ?? 'Untitled Note',
        body: (m['body'] as String?) ?? '',
        updatedAt: (m['updatedAt'] as num?)?.toInt() ??
            DateTime.now().millisecondsSinceEpoch,
      );
}

class LauncherReminder {
  final String id;
  final String text;
  final bool done;

  const LauncherReminder({
    required this.id,
    required this.text,
    required this.done,
  });

  LauncherReminder copyWith({String? text, bool? done}) => LauncherReminder(
        id: id,
        text: text ?? this.text,
        done: done ?? this.done,
      );

  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'done': done};

  factory LauncherReminder.fromJson(Map<String, dynamic> m) => LauncherReminder(
        id: (m['id'] as String?) ?? '',
        text: (m['text'] as String?) ?? '',
        done: (m['done'] as bool?) ?? false,
      );
}

class FavoriteContact {
  final String name;
  final String number;
  final String label;

  const FavoriteContact({
    required this.name,
    required this.number,
    this.label = 'mobile',
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'number': number,
        'label': label,
      };

  factory FavoriteContact.fromJson(Map<String, dynamic> m) => FavoriteContact(
        name: (m['name'] as String?) ?? '',
        number: (m['number'] as String?) ?? '',
        label: (m['label'] as String?) ?? 'mobile',
      );
}

class LauncherProvider extends ChangeNotifier {
  late SharedPreferences _prefs;
  bool _initialized = false;

  bool _hasCompletedIntro = false;
  bool _isDarkMode = true;
  double _iconSize = 60.0;
  double _iconRadius = 15.0;
  int _gridColumns = 4;
  int _gridRows = 6;
  double _glassBlur = 22.0;
  bool _soundsEnabled = true;
  bool _hapticsEnabled = true;
  bool _dynamicIslandEnabled = true;
  bool _showLabels = true;
  bool _showBadges = true;
  bool _iosIconPackEnabled = true;
  bool _hideSystemStatusBar = true;

  String _assistantName = 'Siri';
  bool _voiceWakeEnabled = false;
  double _voiceRate = 1.04;
  double _voicePitch = 1.0;

  String _clockTypography = 'rounded'; // rounded | thin | heavy
  String _iconAppearance = 'light'; // light | dark | tinted
  bool _alwaysOnDisplay = true;
  bool _blurHomeWallpaper = false;
  String? _customWallpaperPath;

  int _wallpaperIndex = 0;
  List<String> _dockPackages = [];
  List<String> _hiddenPackages = [];
  List<String> _appOrder = [];
  Map<String, List<String>> _customFolders = {};

  // Real Apple Home Screen Widgets (2 slots on Page 1 top row, customizable via + Widget Gallery)
  List<String> _homeWidgets = ['weather', 'batteries'];
  List<LauncherNote> _notes = [];
  List<LauncherReminder> _reminders = [];
  List<FavoriteContact> _favoriteContacts = [];
  Map<String, String> _contactNotes = {};

  bool get initialized => _initialized;
  bool get hasCompletedIntro => _hasCompletedIntro;
  bool get isDarkMode => _isDarkMode;
  double get iconSize => _iconSize;
  double get iconRadius => _iconRadius;
  int get gridColumns => _gridColumns;
  int get gridRows => _gridRows;
  double get glassBlur => _glassBlur;
  bool get soundsEnabled => _soundsEnabled;
  bool get hapticsEnabled => _hapticsEnabled;
  bool get dynamicIslandEnabled => _dynamicIslandEnabled;
  bool get showLabels => _showLabels;
  bool get showBadges => _showBadges;
  bool get iosIconPackEnabled => _iosIconPackEnabled;
  bool get hideSystemStatusBar => _hideSystemStatusBar;

  String get assistantName => _assistantName;
  bool get voiceWakeEnabled => _voiceWakeEnabled;
  double get voiceRate => _voiceRate;
  double get voicePitch => _voicePitch;

  String get clockTypography => _clockTypography;
  String get iconAppearance => _iconAppearance;
  bool get alwaysOnDisplay => _alwaysOnDisplay;
  bool get blurHomeWallpaper => _blurHomeWallpaper;
  String? get customWallpaperPath => _customWallpaperPath;

  int get wallpaperIndex => _wallpaperIndex;
  List<String> get dockPackages => _dockPackages;
  List<String> get hiddenPackages => _hiddenPackages;
  List<String> get appOrder => _appOrder;
  Map<String, List<String>> get customFolders => _customFolders;

  List<String> get homeWidgets => _homeWidgets;
  List<LauncherNote> get notes => _notes;
  List<LauncherReminder> get reminders => _reminders;
  List<FavoriteContact> get favoriteContacts => _favoriteContacts;
  Map<String, String> get contactNotes => _contactNotes;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _hasCompletedIntro = _prefs.getBool('hasCompletedIntro') ?? false;
    _isDarkMode = _prefs.getBool('isDarkMode') ?? true;
    _iconSize = _prefs.getDouble('iconSize') ?? 60.0;
    _iconRadius = _prefs.getDouble('iconRadius') ?? 15.0;
    _gridColumns = _prefs.getInt('gridColumns') ?? 4;
    _gridRows = _prefs.getInt('gridRows') ?? 6;
    _glassBlur = _prefs.getDouble('glassBlur') ?? 22.0;
    _soundsEnabled = _prefs.getBool('soundsEnabled') ?? true;
    _hapticsEnabled = _prefs.getBool('hapticsEnabled') ?? true;
    _dynamicIslandEnabled = _prefs.getBool('dynamicIslandEnabled') ?? true;
    _showLabels = _prefs.getBool('showLabels') ?? true;
    _showBadges = _prefs.getBool('showBadges') ?? true;
    _iosIconPackEnabled = _prefs.getBool('iosIconPackEnabled') ?? true;
    _hideSystemStatusBar = _prefs.getBool('hideSystemStatusBar') ?? true;

    final savedAssistant = _prefs.getString('assistantName');
    _assistantName = (savedAssistant != null && savedAssistant.trim().isNotEmpty)
        ? savedAssistant.trim()
        : 'Siri';
    _voiceWakeEnabled = _prefs.getBool('voiceWakeEnabledV2') ?? false;
    _voiceRate = _prefs.getDouble('voiceRate') ?? 1.04;
    _voicePitch = _prefs.getDouble('voicePitch') ?? 1.0;

    _clockTypography = _prefs.getString('clockTypography') ?? 'rounded';
    _iconAppearance = _prefs.getString('iconAppearance') ?? 'light';
    _alwaysOnDisplay = _prefs.getBool('alwaysOnDisplay') ?? true;
    _blurHomeWallpaper = _prefs.getBool('blurHomeWallpaper') ?? false;
    final savedWpPath = _prefs.getString('customWallpaperPath');
    _customWallpaperPath =
        (savedWpPath != null && savedWpPath.isNotEmpty) ? savedWpPath : null;

    _wallpaperIndex = _prefs.getInt('wallpaperIndex') ?? 0;
    _dockPackages = _prefs.getStringList('dockPackages') ?? [];
    _hiddenPackages = _prefs.getStringList('hiddenPackages') ?? [];
    _appOrder = _prefs.getStringList('appOrder') ?? [];

    final savedWidgets = _prefs.getStringList('homeWidgets');
    if (savedWidgets != null && savedWidgets.isNotEmpty) {
      _homeWidgets = savedWidgets;
    }

    _decodeFolders();
    _decodeNotes();
    _decodeReminders();
    _decodeFavorites();
    _decodeContactNotes();

    _initialized = true;
    notifyListeners();
  }

  void _decodeFolders() {
    final raw = _prefs.getString('customFolders');
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _customFolders = decoded.map(
          (k, v) => MapEntry(
            k,
            (v as List<dynamic>).map((e) => e.toString()).toList(),
          ),
        );
      }
    } catch (_) {}
  }

  void _decodeNotes() {
    final raw = _prefs.getString('launcherNotes');
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _notes = list
          .whereType()
          .map((e) => LauncherNote.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {}
  }

  void _decodeReminders() {
    final raw = _prefs.getString('launcherReminders');
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _reminders = list
          .whereType()
          .map((e) => LauncherReminder.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {}
  }

  void _decodeFavorites() {
    final raw = _prefs.getString('favoriteContacts');
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _favoriteContacts = list
          .whereType()
          .map((e) => FavoriteContact.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {}
  }

  void _decodeContactNotes() {
    final raw = _prefs.getString('contactNotes');
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _contactNotes = decoded.map((k, v) => MapEntry(k, v.toString()));
      }
    } catch (_) {}
  }

  Future<void> syncNativeServices() async {
    await NativeLauncherService.setHideSystemStatusBar(_hideSystemStatusBar);
    await NativeLauncherService.stopOverlayService();
    await NativeLauncherService.configureVoice(
      wakeWord: _assistantName,
      alwaysListen: _voiceWakeEnabled,
      speechRate: _voiceRate,
      pitch: _voicePitch,
    );
  }

  Future<void> completeIntro() async {
    _hasCompletedIntro = true;
    await _prefs.setBool('hasCompletedIntro', true);
    await syncNativeServices();
    notifyListeners();
  }

  // Fixed Dock Pinning: always preserves existing resolved dock apps!
  Future<void> toggleDockPin({
    required String packageName,
    required List<String> currentlyDisplayedDock,
  }) async {
    final updated = List<String>.from(
      _dockPackages.isNotEmpty ? _dockPackages : currentlyDisplayedDock,
    );

    if (updated.contains(packageName)) {
      if (updated.length > 1) {
        updated.remove(packageName);
      }
    } else {
      if (updated.length >= 4) {
        updated.removeLast();
      }
      updated.add(packageName);
    }
    _dockPackages = updated;
    await _prefs.setStringList('dockPackages', _dockPackages);
    notifyListeners();
  }

  Future<void> replaceDockSlot({
    required int slotIndex,
    required String newPackageName,
    required List<String> currentlyDisplayedDock,
  }) async {
    final updated = List<String>.from(
      _dockPackages.isNotEmpty ? _dockPackages : currentlyDisplayedDock,
    );
    updated.remove(newPackageName);
    final idx = slotIndex.clamp(0, updated.length);
    if (idx < updated.length) {
      updated[idx] = newPackageName;
    } else {
      updated.add(newPackageName);
    }
    _dockPackages = updated.take(4).toList();
    await _prefs.setStringList('dockPackages', _dockPackages);
    notifyListeners();
  }

  Future<void> setDockPackages(List<String> packages) async {
    _dockPackages = packages.take(4).toList();
    await _prefs.setStringList('dockPackages', _dockPackages);
    notifyListeners();
  }

  // Home Screen Widgets Management
  Future<void> addHomeWidget(String widgetId) async {
    if (_homeWidgets.contains(widgetId)) return;
    _homeWidgets = [..._homeWidgets, widgetId];
    await _prefs.setStringList('homeWidgets', _homeWidgets);
    notifyListeners();
  }

  Future<void> removeHomeWidget(String widgetId) async {
    _homeWidgets = _homeWidgets.where((w) => w != widgetId).toList();
    await _prefs.setStringList('homeWidgets', _homeWidgets);
    notifyListeners();
  }

  Future<void> setHomeWidgets(List<String> widgets) async {
    _homeWidgets = List<String>.from(widgets);
    await _prefs.setStringList('homeWidgets', _homeWidgets);
    notifyListeners();
  }

  // Real Notes Storage
  Future<void> saveNote({
    String? id,
    required String title,
    required String body,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final noteId = id ?? 'note_$now';
    final cleanTitle =
        title.trim().isEmpty ? (body.trim().split('\n').first) : title.trim();
    final updated = LauncherNote(
      id: noteId,
      title: cleanTitle.isEmpty ? 'New Note' : cleanTitle,
      body: body.trim(),
      updatedAt: now,
    );
    _notes = [updated, ..._notes.where((n) => n.id != noteId)];
    await _prefs.setString(
      'launcherNotes',
      jsonEncode(_notes.map((e) => e.toJson()).toList()),
    );
    notifyListeners();
  }

  Future<void> deleteNote(String id) async {
    _notes = _notes.where((n) => n.id != id).toList();
    await _prefs.setString(
      'launcherNotes',
      jsonEncode(_notes.map((e) => e.toJson()).toList()),
    );
    notifyListeners();
  }

  // Real Reminders Storage
  Future<void> addReminder(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final item = LauncherReminder(
      id: 'rem_${DateTime.now().millisecondsSinceEpoch}',
      text: clean,
      done: false,
    );
    _reminders = [item, ..._reminders];
    await _prefs.setString(
      'launcherReminders',
      jsonEncode(_reminders.map((e) => e.toJson()).toList()),
    );
    notifyListeners();
  }

  Future<void> toggleReminder(String id) async {
    _reminders = _reminders
        .map((r) => r.id == id ? r.copyWith(done: !r.done) : r)
        .toList();
    await _prefs.setString(
      'launcherReminders',
      jsonEncode(_reminders.map((e) => e.toJson()).toList()),
    );
    notifyListeners();
  }

  Future<void> deleteReminder(String id) async {
    _reminders = _reminders.where((r) => r.id != id).toList();
    await _prefs.setString(
      'launcherReminders',
      jsonEncode(_reminders.map((e) => e.toJson()).toList()),
    );
    notifyListeners();
  }

  // Real Phone Favorites & Contact Notes
  bool isFavoriteContact(String number) {
    final norm = _normPhone(number);
    return _favoriteContacts.any((c) => _normPhone(c.number) == norm);
  }

  String _normPhone(String s) {
    final digits = s.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 10) return digits.substring(digits.length - 10);
    return digits.isEmpty ? s.trim().toLowerCase() : digits;
  }

  Future<void> toggleFavoriteContact({
    required String name,
    required String number,
  }) async {
    final norm = _normPhone(number);
    if (isFavoriteContact(number)) {
      _favoriteContacts =
          _favoriteContacts.where((c) => _normPhone(c.number) != norm).toList();
    } else {
      _favoriteContacts = [
        ..._favoriteContacts,
        FavoriteContact(name: name, number: number),
      ];
    }
    await _prefs.setString(
      'favoriteContacts',
      jsonEncode(_favoriteContacts.map((e) => e.toJson()).toList()),
    );
    notifyListeners();
  }

  String getContactNote(String number) => _contactNotes[_normPhone(number)] ?? '';

  Future<void> saveContactNote(String number, String note) async {
    final key = _normPhone(number);
    if (note.trim().isEmpty) {
      _contactNotes.remove(key);
    } else {
      _contactNotes[key] = note.trim();
    }
    await _prefs.setString('contactNotes', jsonEncode(_contactNotes));
    notifyListeners();
  }

  // Siri / Jarvis Voice Assistant Setters
  Future<void> setAssistantName(String name) async {
    final clean = name.trim().isEmpty ? 'Siri' : name.trim();
    _assistantName = clean;
    await _prefs.setString('assistantName', clean);
    await NativeLauncherService.configureVoice(
      wakeWord: _assistantName,
      alwaysListen: _voiceWakeEnabled,
      speechRate: _voiceRate,
      pitch: _voicePitch,
    );
    notifyListeners();
  }

  Future<void> setVoiceWakeEnabled(bool value) async {
    _voiceWakeEnabled = value;
    await _prefs.setBool('voiceWakeEnabledV2', value);
    await NativeLauncherService.configureVoice(
      wakeWord: _assistantName,
      alwaysListen: _voiceWakeEnabled,
      speechRate: _voiceRate,
      pitch: _voicePitch,
    );
    notifyListeners();
  }

  Future<void> setVoiceRate(double value) async {
    _voiceRate = value.clamp(0.6, 1.6);
    await _prefs.setDouble('voiceRate', _voiceRate);
    await NativeLauncherService.configureVoice(
      wakeWord: _assistantName,
      alwaysListen: _voiceWakeEnabled,
      speechRate: _voiceRate,
      pitch: _voicePitch,
    );
    notifyListeners();
  }

  Future<void> setVoicePitch(double value) async {
    _voicePitch = value.clamp(0.6, 1.5);
    await _prefs.setDouble('voicePitch', _voicePitch);
    await NativeLauncherService.configureVoice(
      wakeWord: _assistantName,
      alwaysListen: _voiceWakeEnabled,
      speechRate: _voiceRate,
      pitch: _voicePitch,
    );
    notifyListeners();
  }

  // Appearance & Layout Setters
  Future<void> setClockTypography(String style) async {
    _clockTypography = style;
    await _prefs.setString('clockTypography', style);
    notifyListeners();
  }

  Future<void> setIconAppearance(String appearance) async {
    _iconAppearance = appearance;
    await _prefs.setString('iconAppearance', appearance);
    notifyListeners();
  }

  Future<void> setGridLayout({required int columns, required int rows}) async {
    _gridColumns = columns;
    _gridRows = rows;
    await _prefs.setInt('gridColumns', columns);
    await _prefs.setInt('gridRows', rows);
    notifyListeners();
  }

  Future<void> setAlwaysOnDisplay(bool value) async {
    _alwaysOnDisplay = value;
    await _prefs.setBool('alwaysOnDisplay', value);
    notifyListeners();
  }

  Future<void> setBlurHomeWallpaper(bool value) async {
    _blurHomeWallpaper = value;
    await _prefs.setBool('blurHomeWallpaper', value);
    notifyListeners();
  }

  Future<void> setCustomWallpaperPath(String? path) async {
    _customWallpaperPath = path;
    if (path == null || path.isEmpty) {
      await _prefs.remove('customWallpaperPath');
    } else {
      await _prefs.setString('customWallpaperPath', path);
    }
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    _isDarkMode = value;
    await _prefs.setBool('isDarkMode', value);
    notifyListeners();
  }

  Future<void> setIconSize(double value) async {
    _iconSize = value;
    await _prefs.setDouble('iconSize', value);
    notifyListeners();
  }

  Future<void> setIconRadius(double value) async {
    _iconRadius = value;
    await _prefs.setDouble('iconRadius', value);
    notifyListeners();
  }

  Future<void> setGridColumns(int value) async {
    _gridColumns = value;
    await _prefs.setInt('gridColumns', value);
    notifyListeners();
  }

  Future<void> setGlassBlur(double value) async {
    _glassBlur = value;
    await _prefs.setDouble('glassBlur', value);
    notifyListeners();
  }

  Future<void> setSoundsEnabled(bool value) async {
    _soundsEnabled = value;
    await _prefs.setBool('soundsEnabled', value);
    notifyListeners();
  }

  Future<void> setHapticsEnabled(bool value) async {
    _hapticsEnabled = value;
    await _prefs.setBool('hapticsEnabled', value);
    notifyListeners();
  }

  Future<void> setDynamicIslandEnabled(bool value) async {
    _dynamicIslandEnabled = value;
    await _prefs.setBool('dynamicIslandEnabled', value);
    notifyListeners();
  }

  Future<void> setShowLabels(bool value) async {
    _showLabels = value;
    await _prefs.setBool('showLabels', value);
    notifyListeners();
  }

  Future<void> setShowBadges(bool value) async {
    _showBadges = value;
    await _prefs.setBool('showBadges', value);
    notifyListeners();
  }

  Future<void> setIosIconPackEnabled(bool value) async {
    _iosIconPackEnabled = value;
    await _prefs.setBool('iosIconPackEnabled', value);
    notifyListeners();
  }

  Future<void> setHideSystemStatusBar(bool value) async {
    _hideSystemStatusBar = value;
    await _prefs.setBool('hideSystemStatusBar', value);
    await NativeLauncherService.setHideSystemStatusBar(value);
    notifyListeners();
  }

  Future<void> setWallpaperIndex(int index) async {
    _wallpaperIndex = index;
    _customWallpaperPath = null;
    await _prefs.setInt('wallpaperIndex', index);
    await _prefs.remove('customWallpaperPath');
    notifyListeners();
  }

  Future<void> setAppOrder(List<String> packages) async {
    _appOrder = packages;
    await _prefs.setStringList('appOrder', packages);
    notifyListeners();
  }

  Future<void> saveCustomFolder(String folderName, List<String> packages) async {
    if (packages.isEmpty) {
      _customFolders.remove(folderName);
    } else {
      _customFolders[folderName] = packages;
    }
    await _prefs.setString('customFolders', jsonEncode(_customFolders));
    notifyListeners();
  }

  Future<void> removeCustomFolder(String folderName) async {
    _customFolders.remove(folderName);
    await _prefs.setString('customFolders', jsonEncode(_customFolders));
    notifyListeners();
  }

  Future<void> toggleHiddenPackage(String packageName) async {
    if (_hiddenPackages.contains(packageName)) {
      _hiddenPackages.remove(packageName);
    } else {
      _hiddenPackages.add(packageName);
    }
    await _prefs.setStringList('hiddenPackages', _hiddenPackages);
    notifyListeners();
  }

  Future<void> resetDefaults() async {
    _isDarkMode = true;
    _iconSize = 60.0;
    _iconRadius = 15.0;
    _gridColumns = 4;
    _gridRows = 6;
    _glassBlur = 22.0;
    _soundsEnabled = true;
    _hapticsEnabled = true;
    _dynamicIslandEnabled = true;
    _showLabels = true;
    _showBadges = true;
    _iosIconPackEnabled = true;
    _hideSystemStatusBar = true;
    _clockTypography = 'rounded';
    _iconAppearance = 'light';
    _alwaysOnDisplay = true;
    _blurHomeWallpaper = false;
    _customWallpaperPath = null;
    _wallpaperIndex = 0;
    _dockPackages = [];
    _hiddenPackages = [];
    _appOrder = [];
    _customFolders = {};
    _homeWidgets = ['weather', 'batteries'];

    await _prefs.clear();
    await _prefs.setBool('hasCompletedIntro', _hasCompletedIntro);
    await syncNativeServices();
    notifyListeners();
  }
}
