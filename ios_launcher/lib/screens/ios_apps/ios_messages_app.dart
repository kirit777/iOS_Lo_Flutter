import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../core/services/native_launcher_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_theme.dart';
import '../../providers/launcher_provider.dart';

class _SmsMessage {
  final String address;
  final String body;
  final DateTime timestamp;
  final bool isOutgoing;

  const _SmsMessage({
    required this.address,
    required this.body,
    required this.timestamp,
    required this.isOutgoing,
  });
}

class _SmsThread {
  final String address;
  final String displayName;
  final List<_SmsMessage> messages;

  const _SmsThread({
    required this.address,
    required this.displayName,
    required this.messages,
  });

  _SmsMessage get latest => messages.first;
}

class IosMessagesApp extends StatefulWidget {
  final String? initialAddress;
  final String? initialDisplayName;

  const IosMessagesApp({
    super.key,
    this.initialAddress,
    this.initialDisplayName,
  });

  @override
  State<IosMessagesApp> createState() => _IosMessagesAppState();
}

class _IosMessagesAppState extends State<IosMessagesApp> {
  bool _loading = true;
  String _search = '';
  List<_SmsThread> _threads = [];
  Map<String, String> _contactNames = {};

  @override
  void initState() {
    super.initState();
    _loadThreads().then((_) {
      final addr = widget.initialAddress;
      if (!mounted || addr == null || addr.trim().isEmpty) return;
      final existing = _threads.where(
        (t) => _normalizePhone(t.address) == _normalizePhone(addr),
      );
      if (existing.isNotEmpty) {
        _openChat(existing.first);
      } else {
        _openChat(
          _SmsThread(
            address: addr.trim(),
            displayName: (widget.initialDisplayName ?? addr).trim(),
            messages: const [],
          ),
        );
      }
    });
  }

  String _normalizePhone(String input) {
    final digits = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 10) return digits.substring(digits.length - 10);
    return digits.isEmpty ? input.trim().toLowerCase() : digits;
  }

  Future<void> _loadThreads({bool requestPerms = false}) async {
    setState(() => _loading = true);
    if (requestPerms) {
      await [Permission.sms, Permission.contacts].request();
    }

    final contacts = await NativeLauncherService.getContacts();
    final nameMap = <String, String>{};
    for (final c in contacts) {
      final numStr = (c['number'] as String?) ?? '';
      final name = (c['name'] as String?) ?? '';
      if (numStr.isNotEmpty && name.isNotEmpty) {
        nameMap[_normalizePhone(numStr)] = name;
      }
    }

    final rawSms = await NativeLauncherService.getSmsMessages();
    final grouped = <String, List<_SmsMessage>>{};

    for (final item in rawSms) {
      final addr = ((item['address'] as String?) ?? '').trim();
      final body = ((item['body'] as String?) ?? '').trim();
      if (addr.isEmpty || body.isEmpty) continue;
      final ts = (item['timestamp'] as num?)?.toInt() ?? 0;
      final out = (item['isOutgoing'] as bool?) ?? false;

      grouped.putIfAbsent(addr, () => []).add(
            _SmsMessage(
              address: addr,
              body: body,
              timestamp: DateTime.fromMillisecondsSinceEpoch(ts),
              isOutgoing: out,
            ),
          );
    }

    final threads = <_SmsThread>[];
    grouped.forEach((addr, msgs) {
      msgs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      final display = nameMap[_normalizePhone(addr)] ?? addr;
      threads.add(
        _SmsThread(address: addr, displayName: display, messages: msgs),
      );
    });
    threads.sort((a, b) => b.latest.timestamp.compareTo(a.latest.timestamp));

    if (!mounted) return;
    setState(() {
      _contactNames = nameMap;
      _threads = threads;
      _loading = false;
    });
  }

  void _openComposeDialog() {
    final recipientCtrl = TextEditingController();
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('New Message'),
        content: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: CupertinoTextField(
            controller: recipientCtrl,
            keyboardType: TextInputType.phone,
            placeholder: 'Enter phone number',
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              final addr = recipientCtrl.text.trim();
              Navigator.pop(ctx);
              if (addr.isNotEmpty) {
                final display = _contactNames[_normalizePhone(addr)] ?? addr;
                _openChat(
                  _SmsThread(address: addr, displayName: display, messages: []),
                );
              }
            },
            child: const Text('Start'),
          ),
        ],
      ),
    );
  }

  Future<void> _openChat(_SmsThread thread) async {
    await Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => _IosChatDetailScreen(thread: thread),
      ),
    );
    if (mounted) _loadThreads();
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _threads
        : _threads
            .where(
              (t) =>
                  t.displayName.toLowerCase().contains(q) ||
                  t.address.toLowerCase().contains(q) ||
                  t.latest.body.toLowerCase().contains(q),
            )
            .toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.chevron_back,
                          color: IosColors.systemBlue,
                          size: 22,
                        ),
                        Text(
                          'Home',
                          style: TextStyle(
                            color: IosColors.systemBlue,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: _openComposeDialog,
                    child: const Icon(
                      CupertinoIcons.square_pencil,
                      color: IosColors.systemBlue,
                      size: 23,
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 18),
              child: Text(
                'Messages',
                style: TextStyle(
                  color: Color(0xFF1C1C1E),
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.7,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: CupertinoSearchTextField(
                placeholder: 'Search Messages',
                onChanged: (v) => setState(() => _search = v),
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE5E5EA)),
            Expanded(
              child: _loading
                  ? const Center(child: CupertinoActivityIndicator())
                  : filtered.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  CupertinoIcons.chat_bubble_2_fill,
                                  size: 46,
                                  color: IosColors.systemGreen,
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Read Your Real SMS Threads',
                                  style: TextStyle(
                                    color: Color(0xFF1C1C1E),
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Allow SMS permission to view conversations and reply right here.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Color(0xFF8E8E93),
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                CupertinoButton(
                                  color: IosColors.systemBlue,
                                  borderRadius: BorderRadius.circular(14),
                                  onPressed: () =>
                                      _loadThreads(requestPerms: true),
                                  child: const Text(
                                    'Allow SMS Access',
                                    style: TextStyle(color: Colors.white),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          physics: const BouncingScrollPhysics(),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const Divider(
                            height: 1,
                            indent: 74,
                            color: Color(0xFFE5E5EA),
                          ),
                          itemBuilder: (ctx, idx) {
                            final thread = filtered[idx];
                            final latest = thread.latest;
                            return ListTile(
                              onTap: () => _openChat(thread),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              leading: CircleAvatar(
                                radius: 24,
                                backgroundColor: const Color(0xFFE5E5EA),
                                child: Text(
                                  thread.displayName.isNotEmpty
                                      ? thread.displayName[0].toUpperCase()
                                      : 'M',
                                  style: const TextStyle(
                                    color: Color(0xFF1C1C1E),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 17,
                                  ),
                                ),
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      thread.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFF1C1C1E),
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    DateFormat('MMM d').format(latest.timestamp),
                                    style: const TextStyle(
                                      color: Color(0xFF8E8E93),
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  latest.body,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFF6E6E73),
                                    fontSize: 14,
                                    height: 1.25,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IosChatDetailScreen extends StatefulWidget {
  final _SmsThread thread;

  const _IosChatDetailScreen({required this.thread});

  @override
  State<_IosChatDetailScreen> createState() => _IosChatDetailScreenState();
}

class _IosChatDetailScreenState extends State<_IosChatDetailScreen> {
  final TextEditingController _msgCtrl = TextEditingController();
  late List<_SmsMessage> _messages;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _messages = List<_SmsMessage>.from(widget.thread.messages.reversed);
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    final settings = context.read<LauncherProvider>();
    await IosFeedbackService.tap(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );

    setState(() {
      _sending = true;
      _messages.add(
        _SmsMessage(
          address: widget.thread.address,
          body: text,
          timestamp: DateTime.now(),
          isOutgoing: true,
        ),
      );
      _msgCtrl.clear();
    });

    await Permission.sms.request();
    await NativeLauncherService.sendSms(widget.thread.address, text);
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Authentic iOS Messages Header
            Container(
              padding: const EdgeInsets.fromLTRB(10, 6, 14, 10),
              decoration: const BoxDecoration(
                color: Color(0xFAF9F9F9),
                border: Border(
                  bottom: BorderSide(color: Color(0xFFE5E5EA), width: 0.7),
                ),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.chevron_back,
                          color: IosColors.systemBlue,
                          size: 24,
                        ),
                        Text(
                          'Messages',
                          style: TextStyle(
                            color: IosColors.systemBlue,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor:
                              IosColors.systemBlue.withValues(alpha: 0.14),
                          child: Text(
                            widget.thread.displayName.isNotEmpty
                                ? widget.thread.displayName[0].toUpperCase()
                                : 'M',
                            style: const TextStyle(
                              color: IosColors.systemBlue,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.thread.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF1C1C1E),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => NativeLauncherService.placePhoneCall(
                      widget.thread.address,
                    ),
                    child: const Icon(
                      CupertinoIcons.video_camera,
                      color: IosColors.systemBlue,
                      size: 26,
                    ),
                  ),
                ],
              ),
            ),

            // Bubbles List
            Expanded(
              child: ListView.builder(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                itemCount: _messages.length,
                itemBuilder: (ctx, idx) {
                  final msg = _messages[idx];
                  final isOut = msg.isOutgoing;
                  return Align(
                    alignment:
                        isOut ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.74,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isOut
                            ? IosColors.systemBlue
                            : const Color(0xFFE9E9EB),
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(20),
                          topRight: const Radius.circular(20),
                          bottomLeft: Radius.circular(isOut ? 20 : 6),
                          bottomRight: Radius.circular(isOut ? 6 : 20),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            msg.body,
                            style: TextStyle(
                              color: isOut
                                  ? Colors.white
                                  : const Color(0xFF1C1C1E),
                              fontSize: 15,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            DateFormat('h:mm a').format(msg.timestamp),
                            style: TextStyle(
                              color: isOut
                                  ? Colors.white.withValues(alpha: 0.72)
                                  : const Color(0xFF8E8E93),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // Bottom Composer Pill
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE9E9EB),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      CupertinoIcons.add,
                      color: Color(0xFF6E6E73),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.only(left: 14, right: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: const Color(0xFFD1D1D6),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _msgCtrl,
                              style: const TextStyle(
                                color: Color(0xFF1C1C1E),
                                fontSize: 15,
                              ),
                              decoration: const InputDecoration(
                                hintText: 'Text Message',
                                hintStyle: TextStyle(color: Color(0xFF8E8E93)),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding:
                                    EdgeInsets.symmetric(vertical: 9),
                              ),
                              onSubmitted: (_) => _send(),
                            ),
                          ),
                          GestureDetector(
                            onTap: _send,
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: const BoxDecoration(
                                color: IosColors.systemBlue,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                CupertinoIcons.arrow_up,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
