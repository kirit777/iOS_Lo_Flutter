import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_theme.dart';
import '../../providers/launcher_provider.dart';

class IosNotesApp extends StatefulWidget {
  final String? initialNoteId;
  final bool openComposerOnLaunch;

  const IosNotesApp({
    super.key,
    this.initialNoteId,
    this.openComposerOnLaunch = false,
  });

  @override
  State<IosNotesApp> createState() => _IosNotesAppState();
}

class _IosNotesAppState extends State<IosNotesApp> {
  String _search = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.openComposerOnLaunch) {
        _openEditor(null);
      } else if (widget.initialNoteId != null) {
        final notes = context.read<LauncherProvider>().notes;
        final found = notes.where((n) => n.id == widget.initialNoteId);
        if (found.isNotEmpty) {
          _openEditor(found.first);
        }
      }
    });
  }

  void _openEditor(LauncherNote? note) {
    final settings = context.read<LauncherProvider>();
    IosFeedbackService.tap(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => _NoteEditorScreen(note: note),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LauncherProvider>();
    final isDark = provider.isDarkMode;
    final bg = isDark ? Colors.black : const Color(0xFFF2F2F7);
    final card = isDark ? const Color(0xFF1C1C1E) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1C1C1E);
    const accent = Color(0xFFE5A900);

    final q = _search.trim().toLowerCase();
    final notes = q.isEmpty
        ? provider.notes
        : provider.notes
            .where(
              (n) =>
                  n.title.toLowerCase().contains(q) ||
                  n.body.toLowerCase().contains(q),
            )
            .toList();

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
                          color: accent,
                          size: 24,
                        ),
                        Text(
                          'Home',
                          style: TextStyle(
                            color: accent,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => _openEditor(null),
                    child: const Icon(
                      CupertinoIcons.square_pencil,
                      color: accent,
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 10),
              child: Text(
                'Notes',
                style: TextStyle(
                  color: textPrimary,
                  fontSize: 33,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.8,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: CupertinoSearchTextField(
                placeholder: 'Search',
                style: TextStyle(color: textPrimary),
                backgroundColor:
                    isDark ? const Color(0xFF1C1C1E) : const Color(0xFFE5E5EA),
                onChanged: (v) => setState(() => _search = v),
              ),
            ),
            Expanded(
              child: notes.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.doc_text,
                            size: 46,
                            color: textPrimary.withValues(alpha: 0.25),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'No Notes Yet',
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Tap below to write a note synced to your Home widget.',
                            style: TextStyle(
                              color: textPrimary.withValues(alpha: 0.55),
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 16),
                          CupertinoButton(
                            color: accent,
                            borderRadius: BorderRadius.circular(14),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            onPressed: () => _openEditor(null),
                            child: const Text(
                              'New Note',
                              style: TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: notes.length,
                      itemBuilder: (ctx, idx) {
                        final note = notes[idx];
                        final dt = DateTime.fromMillisecondsSinceEpoch(
                          note.updatedAt,
                        );
                        final isFirst = idx == 0;
                        final isLast = idx == notes.length - 1;

                        return Dismissible(
                          key: ValueKey(note.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 22),
                            decoration: BoxDecoration(
                              color: IosColors.systemRed,
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(isFirst ? 14 : 0),
                                bottom: Radius.circular(isLast ? 14 : 0),
                              ),
                            ),
                            child: const Icon(
                              CupertinoIcons.trash_fill,
                              color: Colors.white,
                            ),
                          ),
                          onDismissed: (_) => provider.deleteNote(note.id),
                          child: GestureDetector(
                            onTap: () => _openEditor(note),
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
                              decoration: BoxDecoration(
                                color: card,
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(isFirst ? 14 : 0),
                                  bottom: Radius.circular(isLast ? 14 : 0),
                                ),
                                border: isLast
                                    ? null
                                    : Border(
                                        bottom: BorderSide(
                                          color: isDark
                                              ? Colors.white
                                                  .withValues(alpha: 0.08)
                                              : const Color(0xFFE5E5EA),
                                          width: 0.6,
                                        ),
                                      ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    note.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: textPrimary,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      Text(
                                        DateFormat('MMM d').format(dt),
                                        style: TextStyle(
                                          color: textPrimary.withValues(
                                            alpha: 0.52,
                                          ),
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          note.body.isEmpty
                                              ? 'No additional text'
                                              : note.body
                                                  .replaceAll('\n', ' '),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: textPrimary.withValues(
                                              alpha: 0.52,
                                            ),
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ),
                                    ],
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
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF121214)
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
                  const SizedBox(width: 24),
                  Expanded(
                    child: Text(
                      '${notes.length} ${notes.length == 1 ? 'Note' : 'Notes'}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: textPrimary.withValues(alpha: 0.7),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _openEditor(null),
                    child: const Icon(
                      CupertinoIcons.square_pencil,
                      color: accent,
                      size: 22,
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

class _NoteEditorScreen extends StatefulWidget {
  final LauncherNote? note;

  const _NoteEditorScreen({this.note});

  @override
  State<_NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<_NoteEditorScreen> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _bodyCtrl;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.note?.title ?? '');
    _bodyCtrl = TextEditingController(text: widget.note?.body ?? '');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveAndPop() async {
    if (_saved) return;
    _saved = true;
    final title = _titleCtrl.text.trim();
    final body = _bodyCtrl.text.trim();
    if (title.isNotEmpty || body.isNotEmpty) {
      await context.read<LauncherProvider>().saveNote(
            id: widget.note?.id,
            title: title,
            body: body,
          );
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<LauncherProvider>().isDarkMode;
    final bg = isDark ? Colors.black : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1C1C1E);
    const accent = Color(0xFFE5A900);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 16, 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _saveAndPop,
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.chevron_back,
                          color: accent,
                          size: 24,
                        ),
                        Text(
                          'Notes',
                          style: TextStyle(
                            color: accent,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (widget.note != null)
                    GestureDetector(
                      onTap: () async {
                        await context
                            .read<LauncherProvider>()
                            .deleteNote(widget.note!.id);
                        if (context.mounted) Navigator.pop(context);
                      },
                      child: const Padding(
                        padding: EdgeInsets.only(right: 16),
                        child: Icon(
                          CupertinoIcons.trash,
                          color: IosColors.systemRed,
                          size: 21,
                        ),
                      ),
                    ),
                  GestureDetector(
                    onTap: _saveAndPop,
                    child: const Text(
                      'Done',
                      style: TextStyle(
                        color: accent,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    TextField(
                      controller: _titleCtrl,
                      autofocus: widget.note == null,
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Title',
                        hintStyle: TextStyle(
                          color: textPrimary.withValues(alpha: 0.32),
                        ),
                        border: InputBorder.none,
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _bodyCtrl,
                        maxLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        style: TextStyle(
                          color: textPrimary.withValues(alpha: 0.9),
                          fontSize: 16.5,
                          height: 1.45,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Write your note...',
                          hintStyle: TextStyle(
                            color: textPrimary.withValues(alpha: 0.32),
                          ),
                          border: InputBorder.none,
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
    );
  }
}
