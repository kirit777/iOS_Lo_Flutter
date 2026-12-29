import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/services/native_launcher_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_animations.dart';
import '../../core/theme/ios_theme.dart';
import '../../providers/launcher_provider.dart';
import 'ios_messages_app.dart';

class IosPhoneApp extends StatefulWidget {
  const IosPhoneApp({super.key});

  @override
  State<IosPhoneApp> createState() => _IosPhoneAppState();
}

class _IosPhoneAppState extends State<IosPhoneApp> {
  int _tabIndex = 3; // Keypad default
  int _recentsFilter = 0; // 0 = All, 1 = Missed
  bool _editingFavorites = false;
  String _dialedNumber = '';
  String _contactQuery = '';
  bool _loading = false;
  JsonRecordList _recents = [];
  JsonRecordList _contacts = [];
  final ScrollController _contactsScroll = ScrollController();

  static const _keypadKeys = [
    ('1', ''),
    ('2', 'ABC'),
    ('3', 'DEF'),
    ('4', 'GHI'),
    ('5', 'JKL'),
    ('6', 'MNO'),
    ('7', 'PQRS'),
    ('8', 'TUV'),
    ('9', 'WXYZ'),
    ('*', ''),
    ('0', '+'),
    ('#', ''),
  ];

  static const _alphabet = [
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M',
    'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z', '#',
  ];

  static const Map<String, String> _t9Map = {
    '2': 'abc',
    '3': 'def',
    '4': 'ghi',
    '5': 'jkl',
    '6': 'mno',
    '7': 'pqrs',
    '8': 'tuv',
    '9': 'wxyz',
  };

  @override
  void initState() {
    super.initState();
    _loadPhoneData();
  }

  @override
  void dispose() {
    _contactsScroll.dispose();
    super.dispose();
  }

  Future<void> _loadPhoneData({bool requestPerms = false}) async {
    setState(() => _loading = true);
    if (requestPerms) {
      await [Permission.phone, Permission.contacts].request();
    }
    final contacts = await NativeLauncherService.getContacts();
    final logs = await NativeLauncherService.getCallLogs();
    if (!mounted) return;
    setState(() {
      _contacts = contacts;
      _recents = logs;
      _loading = false;
    });
  }

  Future<void> _dial(String number) async {
    final clean = number.trim();
    if (clean.isEmpty) return;
    final settings = context.read<LauncherProvider>();
    await IosFeedbackService.heavy(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    final granted = await Permission.phone.isGranted;
    await NativeLauncherService.placePhoneCall(clean, direct: granted);
  }

  String _normDigits(String s) {
    final d = s.replaceAll(RegExp(r'[^0-9]'), '');
    return d.length > 10 ? d.substring(d.length - 10) : d;
  }

  void _openContactDetails(String name, String number) {
    final settings = context.read<LauncherProvider>();
    IosFeedbackService.tap(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    final targetDigits = _normDigits(number);
    final contactHistory = _recents.where((log) {
      final logNum = (log['number'] as String?) ?? '';
      return targetDigits.isNotEmpty && _normDigits(logNum) == targetDigits;
    }).toList();

    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => IosContactDetailScreen(
          name: name.isNotEmpty ? name : number,
          phoneNumber: number,
          callHistory: contactHistory,
        ),
      ),
    );
  }

  void _appendDigit(String digit) {
    final settings = context.read<LauncherProvider>();
    IosFeedbackService.tap(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    setState(() => _dialedNumber += digit);
  }

  void _backspace() {
    if (_dialedNumber.isEmpty) return;
    final settings = context.read<LauncherProvider>();
    IosFeedbackService.tap(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    setState(() {
      _dialedNumber = _dialedNumber.substring(0, _dialedNumber.length - 1);
    });
  }

  String _nameToT9(String name) {
    final buf = StringBuffer();
    for (final ch in name.toLowerCase().split('')) {
      _t9Map.forEach((digit, chars) {
        if (chars.contains(ch)) buf.write(digit);
      });
    }
    return buf.toString();
  }

  JsonRecord? _findT9Match() {
    if (_dialedNumber.length < 2 || _contacts.isEmpty) return null;
    final cleanDigits = _dialedNumber.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanDigits.isEmpty) return null;

    for (final c in _contacts) {
      final numStr = ((c['number'] as String?) ?? '')
          .replaceAll(RegExp(r'[^0-9]'), '');
      final name = (c['name'] as String?) ?? '';
      if (numStr.contains(cleanDigits) ||
          _nameToT9(name).contains(cleanDigits)) {
        return c;
      }
    }
    return null;
  }

  String _formatRecentsDate(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final itemDay = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(itemDay).inDays;
    if (diff == 0) return DateFormat('h:mm a').format(dt);
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return DateFormat('EEEE').format(dt);
    return DateFormat('M/d/yy').format(dt);
  }

  String _formatDuration(int seconds) {
    if (seconds <= 0) return '';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    if (m == 0) return '${s}s';
    return '${m}m ${s}s';
  }

  void _openAddFavoritePicker() {
    final settings = context.read<LauncherProvider>();
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.72,
        decoration: const BoxDecoration(
          color: Color(0xFFF2F2F7),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: Row(
                  children: [
                    const Text(
                      'Add Favorite',
                      style: TextStyle(
                        color: Color(0xFF1C1C1E),
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Done'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFE5E5EA)),
              Expanded(
                child: _contacts.isEmpty
                    ? _buildPermEmptyState(
                        title: 'No Contacts Loaded',
                        subtitle: 'Allow Contacts permission first.',
                      )
                    : ListView.separated(
                        physics: const BouncingScrollPhysics(),
                        itemCount: _contacts.length,
                        separatorBuilder: (_, __) => const Divider(
                          height: 1,
                          indent: 16,
                          color: Color(0xFFE5E5EA),
                        ),
                        itemBuilder: (cCtx, idx) {
                          final c = _contacts[idx];
                          final name = (c['name'] as String?) ?? 'Contact';
                          final numStr = (c['number'] as String?) ?? '';
                          final isFav = settings.isFavoriteContact(numStr);
                          return ListTile(
                            tileColor: Colors.white,
                            title: Text(
                              name,
                              style: const TextStyle(
                                color: Color(0xFF1C1C1E),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              numStr,
                              style: const TextStyle(
                                color: Color(0xFF8E8E93),
                                fontSize: 13,
                              ),
                            ),
                            trailing: Icon(
                              isFav
                                  ? CupertinoIcons.star_fill
                                  : CupertinoIcons.add_circled,
                              color: isFav
                                  ? IosColors.systemOrange
                                  : IosColors.systemBlue,
                            ),
                            onTap: () {
                              settings.toggleFavoriteContact(
                                name: name,
                                number: numStr,
                              );
                              Navigator.pop(ctx);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<LauncherProvider>().isDarkMode;
    final bg = isDark ? Colors.black : Colors.white;
    final navBg = isDark ? const Color(0xF5121214) : const Color(0xFAF9F9F9);
    final navBorder = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFFE5E5EA);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        bottom: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: switch (_tabIndex) {
            0 => _buildFavoritesTab(isDark),
            1 => _buildRecentsTab(isDark),
            2 => _buildContactsTab(isDark),
            3 => _buildKeypadTab(isDark),
            _ => _buildVoicemailTab(isDark),
          },
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: navBg,
          border: Border(top: BorderSide(color: navBorder, width: 0.6)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: [
                _PhoneNavItem(
                  icon: CupertinoIcons.star_fill,
                  label: 'Favorites',
                  active: _tabIndex == 0,
                  onTap: () => setState(() => _tabIndex = 0),
                ),
                _PhoneNavItem(
                  icon: CupertinoIcons.clock_fill,
                  label: 'Recents',
                  active: _tabIndex == 1,
                  onTap: () {
                    setState(() => _tabIndex = 1);
                    if (_recents.isEmpty) _loadPhoneData(requestPerms: true);
                  },
                ),
                _PhoneNavItem(
                  icon: CupertinoIcons.person_crop_circle_fill,
                  label: 'Contacts',
                  active: _tabIndex == 2,
                  onTap: () {
                    setState(() => _tabIndex = 2);
                    if (_contacts.isEmpty) _loadPhoneData(requestPerms: true);
                  },
                ),
                _PhoneNavItem(
                  icon: CupertinoIcons.circle_grid_3x3_fill,
                  label: 'Keypad',
                  active: _tabIndex == 3,
                  onTap: () => setState(() => _tabIndex = 3),
                ),
                _PhoneNavItem(
                  icon: CupertinoIcons.recordingtape,
                  label: 'Voicemail',
                  active: _tabIndex == 4,
                  onTap: () => setState(() => _tabIndex = 4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 0: FAVORITES
  // ---------------------------------------------------------------------------
  Widget _buildFavoritesTab(bool isDark) {
    final settings = context.watch<LauncherProvider>();
    final favorites = settings.favoriteContacts;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1C1C1E);
    final divColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFFE5E5EA);

    return Column(
      key: const ValueKey('fav_tab'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 16, 4),
          child: Row(
            children: [
              GestureDetector(
                onTap: _openAddFavoritePicker,
                child: const Icon(
                  CupertinoIcons.add,
                  color: IosColors.systemBlue,
                  size: 25,
                ),
              ),
              const Spacer(),
              if (favorites.isNotEmpty)
                GestureDetector(
                  onTap: () =>
                      setState(() => _editingFavorites = !_editingFavorites),
                  child: Text(
                    _editingFavorites ? 'Done' : 'Edit',
                    style: const TextStyle(
                      color: IosColors.systemBlue,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                )
              else
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Text(
                    'Close',
                    style: TextStyle(
                      color: IosColors.systemBlue,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
          child: Text(
            'Favorites',
            style: TextStyle(
              color: textPrimary,
              fontSize: 33,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.7,
            ),
          ),
        ),
        Divider(height: 1, color: divColor),
        Expanded(
          child: favorites.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'No Favorites',
                          style: TextStyle(
                            color: textPrimary.withValues(alpha: 0.72),
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Tap + above or star any contact inside Contact Details.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: textPrimary.withValues(alpha: 0.48),
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        CupertinoButton(
                          color: IosColors.systemBlue,
                          borderRadius: BorderRadius.circular(14),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          onPressed: _openAddFavoritePicker,
                          child: const Text(
                            'Add Favorite',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  itemCount: favorites.length,
                  separatorBuilder: (_, __) =>
                      Divider(height: 1, indent: 68, color: divColor),
                  itemBuilder: (ctx, idx) {
                    final fav = favorites[idx];
                    return ListTile(
                      onTap: () => _dial(fav.number),
                      leading: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_editingFavorites)
                            GestureDetector(
                              onTap: () => settings.toggleFavoriteContact(
                                name: fav.name,
                                number: fav.number,
                              ),
                              child: const Padding(
                                padding: EdgeInsets.only(right: 10),
                                child: Icon(
                                  CupertinoIcons.minus_circle_fill,
                                  color: IosColors.systemRed,
                                  size: 22,
                                ),
                              ),
                            ),
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: isDark
                                ? const Color(0xFF2C2C2E)
                                : const Color(0xFFE5E5EA),
                            child: Text(
                              fav.name.isNotEmpty
                                  ? fav.name[0].toUpperCase()
                                  : 'F',
                              style: TextStyle(
                                color: textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      title: Text(
                        fav.name,
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Row(
                        children: [
                          const Icon(
                            CupertinoIcons.phone_fill,
                            size: 12,
                            color: Color(0xFF8E8E93),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${fav.label} • ${fav.number}',
                            style: const TextStyle(
                              color: Color(0xFF8E8E93),
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                      trailing: GestureDetector(
                        onTap: () => _openContactDetails(fav.name, fav.number),
                        child: const Icon(
                          CupertinoIcons.info_circle,
                          color: IosColors.systemBlue,
                          size: 22,
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 1: RECENTS (All / Missed Segmented Control + Real Duration + Details)
  // ---------------------------------------------------------------------------
  Widget _buildRecentsTab(bool isDark) {
    final textPrimary = isDark ? Colors.white : const Color(0xFF1C1C1E);
    final divColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFFE5E5EA);

    final filtered = _recentsFilter == 1
        ? _recents.where((e) => (e['type'] as String?) == 'missed').toList()
        : _recents;

    return Column(
      key: const ValueKey('recents_tab'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(
                  CupertinoIcons.chevron_back,
                  color: IosColors.systemBlue,
                  size: 23,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: 170,
                child: CupertinoSlidingSegmentedControl<int>(
                  groupValue: _recentsFilter,
                  backgroundColor: isDark
                      ? const Color(0xFF242426)
                      : const Color(0xFFE5E5EA),
                  thumbColor: isDark ? const Color(0xFF48484A) : Colors.white,
                  children: {
                    0: Text(
                      'All',
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    1: Text(
                      'Missed',
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  },
                  onValueChanged: (v) {
                    if (v != null) setState(() => _recentsFilter = v);
                  },
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _loadPhoneData(requestPerms: true),
                child: const Icon(
                  CupertinoIcons.refresh,
                  color: IosColors.systemBlue,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
          child: Text(
            'Recents',
            style: TextStyle(
              color: textPrimary,
              fontSize: 33,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.7,
            ),
          ),
        ),
        Divider(height: 1, color: divColor),
        Expanded(
          child: _loading
              ? const Center(child: CupertinoActivityIndicator())
              : filtered.isEmpty
                  ? _buildPermEmptyState(
                      title: _recentsFilter == 1
                          ? 'No Missed Calls'
                          : 'No Recent Calls',
                      subtitle:
                          'Grant Phone & Call Log permission to view your call history.',
                    )
                  : ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) =>
                          Divider(height: 1, indent: 46, color: divColor),
                      itemBuilder: (ctx, idx) {
                        final item = filtered[idx];
                        final name = (item['name'] as String?) ?? '';
                        final numStr = (item['number'] as String?) ?? '';
                        final type = (item['type'] as String?) ?? 'incoming';
                        final ts = (item['timestamp'] as num?)?.toInt() ?? 0;
                        final dur = (item['duration'] as num?)?.toInt() ?? 0;
                        final dt = DateTime.fromMillisecondsSinceEpoch(ts);
                        final isMissed = type == 'missed';
                        final durText = _formatDuration(dur);

                        return ListTile(
                          onTap: () => _dial(numStr),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 2,
                          ),
                          leading: SizedBox(
                            width: 22,
                            child: type == 'outgoing'
                                ? const Icon(
                                    CupertinoIcons.phone_arrow_up_right,
                                    size: 16,
                                    color: Color(0xFF8E8E93),
                                  )
                                : const SizedBox.shrink(),
                          ),
                          title: Text(
                            name.isNotEmpty ? name : numStr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color:
                                  isMissed ? IosColors.systemRed : textPrimary,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            durText.isNotEmpty
                                ? 'mobile • $durText'
                                : (isMissed ? 'Missed Call' : 'mobile'),
                            style: const TextStyle(
                              color: Color(0xFF8E8E93),
                              fontSize: 13,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _formatRecentsDate(dt),
                                style: const TextStyle(
                                  color: Color(0xFF8E8E93),
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(width: 10),
                              GestureDetector(
                                onTap: () => _openContactDetails(name, numStr),
                                child: const Icon(
                                  CupertinoIcons.info_circle,
                                  color: IosColors.systemBlue,
                                  size: 22,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 2: CONTACTS (A-Z Grouped Sections + Right Alphabet Index Bar)
  // ---------------------------------------------------------------------------
  Widget _buildContactsTab(bool isDark) {
    final textPrimary = isDark ? Colors.white : const Color(0xFF1C1C1E);
    final divColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFFE5E5EA);
    final sectionBg =
        isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7);

    final q = _contactQuery.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _contacts
        : _contacts.where((c) {
            final name = ((c['name'] as String?) ?? '').toLowerCase();
            final numStr = ((c['number'] as String?) ?? '').toLowerCase();
            return name.contains(q) || numStr.contains(q);
          }).toList();

    // Build flattened A-Z sectioned list
    final rows = <dynamic>[]; // String header OR JsonRecord contact
    final headerIndex = <String, int>{};
    String lastLetter = '';

    for (final c in filtered) {
      final name = ((c['name'] as String?) ?? '').trim();
      final firstChar =
          name.isNotEmpty ? name[0].toUpperCase() : '#';
      final letter =
          RegExp(r'^[A-Z]$').hasMatch(firstChar) ? firstChar : '#';
      if (letter != lastLetter) {
        headerIndex[letter] = rows.length;
        rows.add(letter);
        lastLetter = letter;
      }
      rows.add(c);
    }

    return Column(
      key: const ValueKey('contacts_tab'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(
                      CupertinoIcons.chevron_back,
                      color: IosColors.systemBlue,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Contacts',
                    style: TextStyle(
                      color: textPrimary,
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.7,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${filtered.length}',
                    style: const TextStyle(
                      color: Color(0xFF8E8E93),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              CupertinoSearchTextField(
                placeholder: 'Search',
                style: TextStyle(color: textPrimary),
                backgroundColor:
                    isDark ? const Color(0xFF1C1C1E) : const Color(0xFFE5E5EA),
                onChanged: (v) => setState(() => _contactQuery = v),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: divColor),
        Expanded(
          child: _loading
              ? const Center(child: CupertinoActivityIndicator())
              : filtered.isEmpty
                  ? _buildPermEmptyState(
                      title: 'No Contacts Loaded',
                      subtitle:
                          'Grant Contacts access to browse your A–Z phonebook.',
                    )
                  : Stack(
                      children: [
                        ListView.builder(
                          controller: _contactsScroll,
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.only(right: 22, bottom: 24),
                          itemCount: rows.length,
                          itemBuilder: (ctx, idx) {
                            final row = rows[idx];
                            if (row is String) {
                              return Container(
                                height: 28,
                                color: sectionBg,
                                alignment: Alignment.centerLeft,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                child: Text(
                                  row,
                                  style: TextStyle(
                                    color: textPrimary.withValues(alpha: 0.7),
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              );
                            }
                            final item = row as JsonRecord;
                            final name = (item['name'] as String?) ?? 'Contact';
                            final numStr = (item['number'] as String?) ?? '';
                            return InkWell(
                              onTap: () => _openContactDetails(name, numStr),
                              child: Container(
                                height: 50,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: divColor,
                                      width: 0.6,
                                    ),
                                  ),
                                ),
                                alignment: Alignment.centerLeft,
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: textPrimary,
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    const Icon(
                                      CupertinoIcons.chevron_right,
                                      color: Color(0xFF8E8E93),
                                      size: 14,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        // Authentic iOS A-Z Alphabet Index Rail
                        Positioned(
                          right: 2,
                          top: 8,
                          bottom: 8,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: _alphabet.map((letter) {
                              final hasSection =
                                  headerIndex.containsKey(letter);
                              return GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: hasSection
                                    ? () {
                                        final rowIdx = headerIndex[letter]!;
                                        final offset = (rowIdx * 48.0).clamp(
                                          0.0,
                                          _contactsScroll
                                              .position.maxScrollExtent,
                                        );
                                        _contactsScroll.animateTo(
                                          offset,
                                          duration:
                                              const Duration(milliseconds: 220),
                                          curve: Curves.easeOutCubic,
                                        );
                                      }
                                    : null,
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 4),
                                  child: Text(
                                    letter,
                                    style: TextStyle(
                                      color: hasSection
                                          ? IosColors.systemBlue
                                          : const Color(0xFF8E8E93)
                                              .withValues(alpha: 0.45),
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      height: 1.25,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 3: KEYPAD (With Live T9 Contact Matching)
  // ---------------------------------------------------------------------------
  Widget _buildKeypadTab(bool isDark) {
    final textPrimary = isDark ? Colors.white : const Color(0xFF1C1C1E);
    final t9Match = _findT9Match();

    return Padding(
      key: const ValueKey('keypad_tab'),
      padding: const EdgeInsets.fromLTRB(26, 10, 26, 16),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(
                  CupertinoIcons.chevron_back,
                  color: IosColors.systemBlue,
                  size: 24,
                ),
              ),
              const Spacer(),
            ],
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _dialedNumber.isEmpty ? ' ' : _dialedNumber,
              maxLines: 1,
              style: TextStyle(
                color: textPrimary,
                fontSize: 36,
                fontWeight: FontWeight.w400,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 26,
            child: t9Match != null
                ? GestureDetector(
                    onTap: () => _openContactDetails(
                      (t9Match['name'] as String?) ?? '',
                      (t9Match['number'] as String?) ?? _dialedNumber,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: IosColors.systemBlue.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '${t9Match['name']} • ${t9Match['number']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: IosColors.systemBlue,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                : (_dialedNumber.isNotEmpty
                    ? GestureDetector(
                        onTap: () =>
                            _openContactDetails('Unknown', _dialedNumber),
                        child: const Text(
                          'View Contact Card',
                          style: TextStyle(
                            color: IosColors.systemBlue,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      )
                    : const SizedBox.shrink()),
          ),
          const Spacer(),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 14,
              crossAxisSpacing: 22,
              childAspectRatio: 1.0,
            ),
            itemCount: _keypadKeys.length,
            itemBuilder: (ctx, idx) {
              final (digit, letters) = _keypadKeys[idx];
              return _IosDialButton(
                digit: digit,
                letters: letters,
                isDark: isDark,
                onTap: () => _appendDigit(digit),
                onLongPress: digit == '0' ? () => _appendDigit('+') : null,
              );
            },
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              const SizedBox(width: 68),
              IosSpringButton(
                pressedScale: 0.90,
                showGlassFlash: false,
                onTap: () => _dial(_dialedNumber),
                child: Container(
                  width: 74,
                  height: 74,
                  decoration: const BoxDecoration(
                    color: IosColors.systemGreen,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.phone_fill,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ),
              SizedBox(
                width: 68,
                child: _dialedNumber.isNotEmpty
                    ? GestureDetector(
                        onTap: _backspace,
                        onLongPress: () => setState(() => _dialedNumber = ''),
                        child: Icon(
                          CupertinoIcons.delete_left_fill,
                          color: isDark
                              ? const Color(0xFF48484A)
                              : const Color(0xFFC7C7CC),
                          size: 27,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 4: VOICEMAIL
  // ---------------------------------------------------------------------------
  Widget _buildVoicemailTab(bool isDark) {
    final textPrimary = isDark ? Colors.white : const Color(0xFF1C1C1E);
    return Center(
      key: const ValueKey('voicemail_tab'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            CupertinoIcons.recordingtape,
            size: 46,
            color: Color(0xFF8E8E93),
          ),
          const SizedBox(height: 10),
          Text(
            'Voicemail',
            style: TextStyle(
              color: textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Call your carrier voicemail directly.',
            style: TextStyle(color: Color(0xFF8E8E93), fontSize: 14),
          ),
          const SizedBox(height: 16),
          CupertinoButton(
            color: IosColors.systemBlue,
            borderRadius: BorderRadius.circular(14),
            onPressed: () => _dial('123'),
            child: const Text(
              'Call Voicemail',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermEmptyState({
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Color(0xFF8E8E93),
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF8E8E93),
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 16),
            CupertinoButton(
              color: IosColors.systemBlue,
              borderRadius: BorderRadius.circular(14),
              onPressed: () => _loadPhoneData(requestPerms: true),
              child: const Text(
                'Allow Access',
                style: TextStyle(color: Colors.white, fontSize: 14.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// ULTRA-DETAILED iOS 18 CONTACT POSTER & DETAILS SCREEN
// -----------------------------------------------------------------------------
class IosContactDetailScreen extends StatefulWidget {
  final String name;
  final String phoneNumber;
  final JsonRecordList callHistory;

  const IosContactDetailScreen({
    super.key,
    required this.name,
    required this.phoneNumber,
    this.callHistory = const [],
  });

  @override
  State<IosContactDetailScreen> createState() => _IosContactDetailScreenState();
}

class _IosContactDetailScreenState extends State<IosContactDetailScreen> {
  late final TextEditingController _noteCtrl;

  @override
  void initState() {
    super.initState();
    final existingNote =
        context.read<LauncherProvider>().getContactNote(widget.phoneNumber);
    _noteCtrl = TextEditingController(text: existingNote);
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  String _initials(String raw) {
    final parts = raw
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '#';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Future<void> _callNow() async {
    final settings = context.read<LauncherProvider>();
    await IosFeedbackService.heavy(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    final granted = await Permission.phone.isGranted;
    await NativeLauncherService.placePhoneCall(
      widget.phoneNumber,
      direct: granted,
    );
  }

  void _messageNow() {
    final settings = context.read<LauncherProvider>();
    IosFeedbackService.tap(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => IosMessagesApp(
          initialAddress: widget.phoneNumber,
          initialDisplayName: widget.name,
        ),
      ),
    );
  }

  Future<void> _mailNow() async {
    final uri = Uri(scheme: 'mailto');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LauncherProvider>();
    final isDark = provider.isDarkMode;
    final isFav = provider.isFavoriteContact(widget.phoneNumber);
    final bg = isDark ? Colors.black : const Color(0xFFF2F2F7);
    final card = isDark ? const Color(0xFF1C1C1E) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1C1C1E);
    final divColor = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : const Color(0xFFE5E5EA);

    return Scaffold(
      backgroundColor: bg,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // iOS 18 Full-Bleed Contact Poster Header
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.fromLTRB(
                16,
                MediaQuery.of(context).padding.top + 8,
                16,
                22,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF545B69),
                    Color(0xFF393E4A),
                    Color(0xFF23262E),
                  ],
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.24),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                CupertinoIcons.chevron_back,
                                color: Colors.white,
                                size: 18,
                              ),
                              Text(
                                'Contacts',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(
                            ClipboardData(
                              text: '${widget.name}: ${widget.phoneNumber}',
                            ),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Contact copied'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.24),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Text(
                            'Copy',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFAEB4C0), Color(0xFF7B808C)],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                        width: 2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _initials(widget.name),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 38,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    widget.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: _PosterActionButton(
                          icon: CupertinoIcons.chat_bubble_fill,
                          label: 'message',
                          onTap: _messageNow,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: _PosterActionButton(
                          icon: CupertinoIcons.phone_fill,
                          label: 'call',
                          onTap: _callNow,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: _PosterActionButton(
                          icon: CupertinoIcons.video_camera_solid,
                          label: 'video',
                          onTap: _callNow,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: _PosterActionButton(
                          icon: CupertinoIcons.mail_solid,
                          label: 'mail',
                          onTap: _mailNow,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Contact Body Cards
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Mobile Number Card
                GestureDetector(
                  onTap: _callNow,
                  onLongPress: () {
                    Clipboard.setData(ClipboardData(text: widget.phoneNumber));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Phone number copied'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'mobile',
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.phoneNumber,
                          style: const TextStyle(
                            color: IosColors.systemBlue,
                            fontSize: 17.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Recent Call History with This Contact
                if (widget.callHistory.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Recent Calls',
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...widget.callHistory.take(5).map((log) {
                          final type = (log['type'] as String?) ?? 'incoming';
                          final ts = (log['timestamp'] as num?)?.toInt() ?? 0;
                          final dur = (log['duration'] as num?)?.toInt() ?? 0;
                          final dt = DateTime.fromMillisecondsSinceEpoch(ts);
                          final label = switch (type) {
                            'outgoing' => 'Outgoing Call',
                            'missed' => 'Missed Call',
                            _ => 'Incoming Call',
                          };
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Text(
                                  DateFormat('MMM d, h:mm a').format(dt),
                                  style: TextStyle(
                                    color: textPrimary.withValues(alpha: 0.58),
                                    fontSize: 13,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  dur > 0 ? '$label (${dur}s)' : label,
                                  style: TextStyle(
                                    color: type == 'missed'
                                        ? IosColors.systemRed
                                        : textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],

                // Editable Notes Card (Real Persistent Notes)
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Notes',
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      TextField(
                        controller: _noteCtrl,
                        maxLines: 3,
                        minLines: 1,
                        style: TextStyle(color: textPrimary, fontSize: 15),
                        decoration: InputDecoration(
                          hintText: 'Add a note for ${widget.name}...',
                          hintStyle: TextStyle(
                            color: textPrimary.withValues(alpha: 0.35),
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.only(top: 6),
                        ),
                        onChanged: (val) => provider.saveContactNote(
                          widget.phoneNumber,
                          val,
                        ),
                      ),
                    ],
                  ),
                ),

                // Action Rows Card
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      _ContactTextRow(
                        label: 'Send Message',
                        color: IosColors.systemBlue,
                        onTap: _messageNow,
                      ),
                      Divider(height: 1, indent: 16, color: divColor),
                      _ContactTextRow(
                        label: 'Share Contact',
                        color: IosColors.systemBlue,
                        onTap: () {
                          Clipboard.setData(
                            ClipboardData(
                              text: '${widget.name} — ${widget.phoneNumber}',
                            ),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Contact card copied for sharing'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                      ),
                      Divider(height: 1, indent: 16, color: divColor),
                      _ContactTextRow(
                        label: isFav
                            ? 'Remove from Favorites'
                            : 'Add to Favorites',
                        color: isFav
                            ? IosColors.systemRed
                            : IosColors.systemBlue,
                        onTap: () {
                          IosFeedbackService.tap(
                            haptics: provider.hapticsEnabled,
                            sounds: provider.soundsEnabled,
                          );
                          provider.toggleFavoriteContact(
                            name: widget.name,
                            number: widget.phoneNumber,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _PosterActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PosterActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IosSpringButton(
      highlightRadius: 14,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactTextRow extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ContactTextRow({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _IosDialButton extends StatefulWidget {
  final String digit;
  final String letters;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _IosDialButton({
    required this.digit,
    required this.letters,
    required this.isDark,
    required this.onTap,
    this.onLongPress,
  });

  @override
  State<_IosDialButton> createState() => _IosDialButtonState();
}

class _IosDialButtonState extends State<_IosDialButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final baseBg =
        widget.isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE9E9EB);
    final activeBg =
        widget.isDark ? const Color(0xFF525256) : const Color(0xFFD1D1D6);
    final fg = widget.isDark ? Colors.white : const Color(0xFF1C1C1E);

    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 85),
        decoration: BoxDecoration(
          color: _down ? activeBg : baseBg,
          shape: BoxShape.circle,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              widget.digit,
              style: TextStyle(
                color: fg,
                fontSize: 33,
                fontWeight: FontWeight.w400,
                height: 1.05,
              ),
            ),
            if (widget.letters.isNotEmpty)
              Text(
                widget.letters,
                style: TextStyle(
                  color: fg.withValues(alpha: 0.8),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PhoneNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _PhoneNavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? IosColors.systemBlue : const Color(0xFF8E8E93);
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
