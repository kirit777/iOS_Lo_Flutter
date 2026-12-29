import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_theme.dart';
import '../../providers/launcher_provider.dart';

class IosRemindersApp extends StatefulWidget {
  const IosRemindersApp({super.key});

  @override
  State<IosRemindersApp> createState() => _IosRemindersAppState();
}

class _IosRemindersAppState extends State<IosRemindersApp> {
  final TextEditingController _inputCtrl = TextEditingController();

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  void _addNew() {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;
    final p = context.read<LauncherProvider>();
    IosFeedbackService.tap(haptics: p.hapticsEnabled, sounds: p.soundsEnabled);
    p.addReminder(text);
    _inputCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LauncherProvider>();
    final isDark = provider.isDarkMode;
    final bg = isDark ? Colors.black : const Color(0xFFF2F2F7);
    final textPrimary = isDark ? Colors.white : const Color(0xFF1C1C1E);
    final reminders = provider.reminders;
    final remaining = reminders.where((r) => !r.done).length;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 16, 4),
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
                          'Home',
                          style: TextStyle(
                            color: IosColors.systemBlue,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  const Text(
                    'Reminders',
                    style: TextStyle(
                      color: IosColors.systemBlue,
                      fontSize: 33,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '$remaining',
                    style: TextStyle(
                      color: textPrimary.withValues(alpha: 0.45),
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: reminders.isEmpty
                  ? Center(
                      child: Text(
                        'No Reminders',
                        style: TextStyle(
                          color: textPrimary.withValues(alpha: 0.45),
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    )
                  : ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: reminders.length,
                      separatorBuilder: (_, __) => Divider(
                        height: 1,
                        indent: 40,
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.10)
                            : const Color(0xFFE5E5EA),
                      ),
                      itemBuilder: (ctx, idx) {
                        final item = reminders[idx];
                        return Dismissible(
                          key: ValueKey(item.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            color: IosColors.systemRed,
                            child: const Icon(
                              CupertinoIcons.trash_fill,
                              color: Colors.white,
                            ),
                          ),
                          onDismissed: (_) => provider.deleteReminder(item.id),
                          child: InkWell(
                            onTap: () {
                              IosFeedbackService.tap(
                                haptics: provider.hapticsEnabled,
                                sounds: provider.soundsEnabled,
                              );
                              provider.toggleReminder(item.id);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              child: Row(
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: item.done
                                          ? IosColors.systemBlue
                                          : Colors.transparent,
                                      border: Border.all(
                                        color: item.done
                                            ? IosColors.systemBlue
                                            : textPrimary.withValues(
                                                alpha: 0.35,
                                              ),
                                        width: 1.8,
                                      ),
                                    ),
                                    child: item.done
                                        ? const Icon(
                                            CupertinoIcons.check_mark,
                                            color: Colors.white,
                                            size: 14,
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Text(
                                      item.text,
                                      style: TextStyle(
                                        color: item.done
                                            ? textPrimary.withValues(
                                                alpha: 0.42,
                                              )
                                            : textPrimary,
                                        fontSize: 16.5,
                                        decoration: item.done
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF141416)
                    : const Color(0xFFF9F9FB),
                border: Border(
                  top: BorderSide(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : const Color(0xFFE5E5EA),
                    width: 0.6,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: CupertinoTextField(
                      controller: _inputCtrl,
                      placeholder: 'New Reminder...',
                      style: TextStyle(color: textPrimary),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF242426)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      onSubmitted: (_) => _addNew(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: _addNew,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: IosColors.systemBlue,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        CupertinoIcons.add,
                        color: Colors.white,
                        size: 22,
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
