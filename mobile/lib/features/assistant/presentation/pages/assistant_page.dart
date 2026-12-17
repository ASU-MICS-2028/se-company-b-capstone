import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:record/record.dart';

import '../../../../core/widgets/design_system.dart';
import '../../../../l10n/failure_messages.dart';
import '../../../../l10n/formatters.dart';
import '../../../../l10n/l10n.dart';
import '../../data/assistant_history.dart';
import '../../../mechanics/presentation/widgets/location_consent_sheet.dart';
import '../../domain/entities/assistant_entities.dart';
import '../cubit/assistant_cubit.dart';
import '../cubit/assistant_state.dart';
import '../widgets/chat_bubble.dart';

/// Full-screen AutoCare assistant chat, opened from the shell's chat button.
class AssistantPage extends StatelessWidget {
  const AssistantPage({
    super.key,
    this.onClose,
    this.onFindMechanic,
    this.onOpenMechanic,
  });

  final VoidCallback? onClose;

  /// Opens the Mechanics tab; replies that need a mechanic offer it.
  final VoidCallback? onFindMechanic;

  /// Opens the profile of a mechanic the assistant found, by id.
  final ValueChanged<String>? onOpenMechanic;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final started = context.select(
      (AssistantCubit cubit) => cubit.state.messages.length > 1,
    );
    return Scaffold(
      backgroundColor: c.stage,
      appBar: AppBar(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: Border(bottom: BorderSide(color: c.line)),
        titleSpacing: 0,
        leading: CloseButton(
          color: c.ink,
          onPressed: onClose ?? () => Navigator.of(context).maybePop(),
        ),
        title: Row(
          children: [
            const MascotAvatar(size: 40),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.assistantTitle,
                    style: AppTypography.label(
                      c.ink,
                    ).copyWith(fontWeight: FontWeight.w700),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    l10n.assistantSubtitle,
                    style: AppTypography.caption(c.muted),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: l10n.assistantHistory,
            onPressed: () => _showHistory(context),
            icon: Icon(Icons.history_rounded, color: c.ink),
          ),
          if (started)
            IconButton(
              tooltip: l10n.assistantEndChat,
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await context.read<AssistantCubit>().endChat();
                messenger.showSnackBar(
                  SnackBar(content: Text(l10n.assistantChatEnded)),
                );
              },
              icon: Icon(Icons.edit_square, color: c.ink),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: BlocBuilder<AssistantCubit, AssistantState>(
                builder: (context, state) => _Conversation(
                  state: state,
                  onFindMechanic: onFindMechanic,
                  onOpenMechanic: onOpenMechanic,
                ),
              ),
            ),
            const _Composer(),
          ],
        ),
      ),
    );
  }
}

void _showHistory(BuildContext context) {
  final cubit = context.read<AssistantCubit>();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.colors.surface,
    builder: (_) =>
        BlocProvider.value(value: cubit, child: const _HistorySheet()),
  );
}

/// Past chats, newest first: tap to continue one, swipe to delete it.
class _HistorySheet extends StatefulWidget {
  const _HistorySheet();

  @override
  State<_HistorySheet> createState() => _HistorySheetState();
}

class _HistorySheetState extends State<_HistorySheet> {
  List<ChatSession>? _sessions;

  @override
  void initState() {
    super.initState();
    context.read<AssistantCubit>().sessions().then((sessions) {
      if (mounted) setState(() => _sessions = sessions);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final cubit = context.read<AssistantCubit>();
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Text(
                l10n.assistantHistory,
                style: AppTypography.h2(c.ink),
              ),
            ),
            Flexible(
              child: Builder(
                builder: (context) {
                  final sessions = _sessions;
                  if (sessions == null) {
                    return const Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (sessions.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.sm,
                        AppSpacing.lg,
                        AppSpacing.xl,
                      ),
                      child: Text(
                        l10n.assistantHistoryEmpty,
                        style: AppTypography.body(c.muted),
                      ),
                    );
                  }
                  return ListView.builder(
                    shrinkWrap: true,
                    itemCount: sessions.length,
                    itemBuilder: (context, i) {
                      final session = sessions[i];
                      return Dismissible(
                        key: ValueKey(session.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: c.overdueTint,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: AppSpacing.lg),
                          child: Icon(
                            Icons.delete_outline_rounded,
                            color: c.overdue,
                            semanticLabel: l10n.assistantDeleteChat,
                          ),
                        ),
                        onDismissed: (_) {
                          cubit.deleteSession(session.id);
                          // Removed in this frame: a dismissed tile must
                          // leave the tree at once.
                          setState(() => sessions.remove(session));
                        },
                        child: _HistoryTile(
                          session: session,
                          onTap: () {
                            cubit.openSession(session);
                            Navigator.of(context).pop();
                          },
                        ),
                      );
                    },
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

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.session, required this.onTap});

  final ChatSession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final opening = session.opening;
    final title = switch (opening) {
      ChatMessage(text: final t) when t.isNotEmpty => t,
      ChatMessage(audio: final a?) => l10n.assistantEngineSound(
        formatClip(a.duration),
      ),
      ChatMessage(imagePath: _?) => l10n.assistantPhoto,
      _ => l10n.assistantTitle,
    };
    final (icon, color) = switch (session.urgency) {
      Urgency.stop => (Icons.dangerous_rounded, c.overdue),
      Urgency.soon => (Icons.warning_amber_rounded, c.warn),
      Urgency.none => (Icons.chat_bubble_outline_rounded, c.muted),
    };
    final open = context.select(
      (AssistantCubit cubit) => cubit.isOpen(session.id),
    );
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      leading: Icon(icon, color: color),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.label(c.ink),
      ),
      subtitle: Text(
        formatDayTime(Localizations.localeOf(context), session.updatedAt),
        style: AppTypography.caption(c.muted),
      ),
      trailing: open
          ? Text(l10n.assistantOpenNow, style: AppTypography.caption(c.accent))
          : Icon(Icons.chevron_right_rounded, color: c.muted),
    );
  }
}

class _Conversation extends StatelessWidget {
  const _Conversation({
    required this.state,
    this.onFindMechanic,
    this.onOpenMechanic,
  });

  final AssistantState state;
  final VoidCallback? onFindMechanic;
  final ValueChanged<String>? onOpenMechanic;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AssistantCubit>();
    final fresh = state.messages.length == 1 && !state.typing;
    final last = state.messages.last;
    final items = <Widget>[
      if (fresh) const _Welcome(),
      for (final m in state.messages)
        ChatBubble(
          key: ValueKey(m.id),
          message: m,
          onRetry: m.failure == null ? null : () => cubit.retry(m.id),
          onFindMechanic: onFindMechanic,
          onOpenMechanic: onOpenMechanic,
        ),
      if (fresh) const _StarterTiles(),
      if (!state.typing &&
          last.role == ChatRole.assistant &&
          last.needsLocation)
        const _LocationPrompt(),
      if (!state.typing &&
          last.role == ChatRole.assistant &&
          last.suggestions.isNotEmpty)
        _QuickReplies(suggestions: last.suggestions),
      if (state.typing) const TypingBubble(),
    ];
    // Reversed so the newest message sits at the bottom and new ones
    // scroll into view without a controller.
    return ListView.separated(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.base,
        AppSpacing.base,
        AppSpacing.base,
        AppSpacing.lg,
      ),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.base),
      itemBuilder: (_, i) => items[items.length - 1 - i],
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Column(
        children: [
          const MascotFigure(height: 120),
          const SizedBox(height: AppSpacing.base),
          Text(
            l10n.assistantWelcomeTitle,
            textAlign: TextAlign.center,
            style: AppTypography.h2(c.ink),
          ),
        ],
      ),
    );
  }
}

/// The three common problems, as large tap targets on a new chat.
class _StarterTiles extends StatelessWidget {
  const _StarterTiles();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final cubit = context.read<AssistantCubit>();
    final starters = [
      (Icons.graphic_eq_rounded, l10n.assistantSuggestNoise),
      (Icons.warning_amber_rounded, l10n.assistantSuggestWarningLight),
      (Icons.battery_alert_rounded, l10n.assistantSuggestNoStart),
    ];
    return Column(
      children: [
        for (final (icon, label) in starters)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Material(
              color: c.surface,
              borderRadius: BorderRadius.circular(AppRadii.lg),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadii.lg),
                onTap: () => cubit.send(text: label),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.base,
                    vertical: AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    border: Border.all(color: c.line),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: c.card,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, size: 20, color: c.accent),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(label, style: AppTypography.label(c.ink)),
                      ),
                      Icon(Icons.chevron_right_rounded, color: c.muted),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Before the first photo or recording is sent: it goes to an AI service
/// (Anthropic, NFR-06). Asked once per user on this phone.
Future<bool> confirmMediaNotice(BuildContext context) async {
  final cubit = context.read<AssistantCubit>();
  if (await cubit.mediaNoticeAccepted()) return true;
  if (!context.mounted) return false;
  final l10n = context.l10n;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.assistantMediaNoticeTitle),
      content: Text(l10n.assistantMediaNoticeBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.assistantSend),
        ),
      ],
    ),
  );
  if (ok != true) return false;
  await cubit.acceptMediaNotice();
  return true;
}

/// Under a reply that needs the driver's location: "Use my location" opens
/// the same consent sheet as Find a mechanic (F2); nothing location-related
/// happens before the tap. Typing a neighbourhood works too.
class _LocationPrompt extends StatelessWidget {
  const _LocationPrompt();

  Future<void> _use(BuildContext context) async {
    final cubit = context.read<AssistantCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    if (!await showLocationConsentSheet(context)) return;
    final failure = await cubit.useMyLocation();
    if (failure != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(failureMessage(l10n, failure))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(left: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ActionChip(
            avatar: Icon(Icons.my_location, size: 18, color: c.accent),
            label: Text(
              context.l10n.assistantUseMyLocation,
              style: AppTypography.label(c.accent),
            ),
            backgroundColor: c.surface,
            side: BorderSide(color: c.accent.withValues(alpha: 0.4)),
            shape: const StadiumBorder(),
            onPressed: () => _use(context),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            context.l10n.assistantTypeNeighbourhood,
            style: AppTypography.caption(c.muted),
          ),
        ],
      ),
    );
  }
}

/// Answers the assistant suggested for its latest reply, one tap to send.
class _QuickReplies extends StatelessWidget {
  const _QuickReplies({required this.suggestions});

  final List<String> suggestions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cubit = context.read<AssistantCubit>();
    return Semantics(
      container: true,
      label: context.l10n.assistantQuickReplies,
      child: Padding(
        padding: const EdgeInsets.only(left: 40),
        child: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final s in suggestions)
              ActionChip(
                label: Text(s, style: AppTypography.label(c.accent)),
                backgroundColor: c.surface,
                side: BorderSide(color: c.accent.withValues(alpha: 0.4)),
                shape: const StadiumBorder(),
                onPressed: () => cubit.send(text: s),
              ),
          ],
        ),
      ),
    );
  }
}

class _Composer extends StatefulWidget {
  const _Composer();

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  static const _maxRecording = Duration(seconds: 30);

  final _text = TextEditingController();
  // Created on first use so the screen builds without the native plugin.
  AudioRecorder? _recorder;
  Timer? _ticker;
  bool _recording = false;
  Duration _elapsed = Duration.zero;
  AudioClip? _audio;
  String? _imagePath;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _recorder?.dispose();
    _text.dispose();
    super.dispose();
  }

  void _toast(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _toggleRecording() async {
    if (_recording) return _stopRecording();
    final recorder = _recorder ??= AudioRecorder();
    final micDenied = context.l10n.assistantMicDenied;
    if (!await recorder.hasPermission()) {
      if (mounted) _toast(micDenied);
      return;
    }
    final path = await newAttachmentPath('.wav');
    await recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: path,
    );
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    final started = DateTime.now();
    setState(() {
      _recording = true;
      _elapsed = Duration.zero;
    });
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) {
      final elapsed = DateTime.now().difference(started);
      if (elapsed >= _maxRecording) {
        _elapsed = _maxRecording;
        _stopRecording();
      } else {
        setState(() => _elapsed = elapsed);
      }
    });
  }

  Future<void> _stopRecording() async {
    if (!_recording) return;
    _ticker?.cancel();
    _recording = false;
    final duration = _elapsed;
    final path = await _recorder?.stop();
    if (!mounted) return;
    setState(() {
      if (path != null) _audio = AudioClip(path: path, duration: duration);
    });
  }

  Future<void> _pickPhoto() async {
    final l10n = context.l10n;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(l10n.assistantTakePhoto),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.assistantChoosePhoto),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (file == null) return;
      // Kept in the app's folder: image_picker's cache is cleared by the OS.
      final kept = await File(
        file.path,
      ).copy(await newAttachmentPath(p.extension(file.path)));
      if (mounted) {
        setState(() => _imagePath = kept.path);
      } else {
        await deleteAttachment(kept.path);
      }
    } on PlatformException {
      if (mounted) _toast(l10n.assistantPhotoFailed);
    } on FileSystemException {
      if (mounted) _toast(l10n.assistantPhotoFailed);
    }
  }

  bool get _hasContent =>
      _text.text.trim().isNotEmpty || _audio != null || _imagePath != null;

  Future<void> _send() async {
    if ((_audio != null || _imagePath != null) &&
        !await confirmMediaNotice(context)) {
      return;
    }
    if (!mounted) return;
    context.read<AssistantCubit>().send(
      text: _text.text,
      audio: _audio,
      imagePath: _imagePath,
    );
    _text.clear();
    setState(() {
      _audio = null;
      _imagePath = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final typing = context.select((AssistantCubit cubit) => cubit.state.typing);
    final canSend = !typing && !_recording && _hasContent;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_audio != null || _imagePath != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xs,
                AppSpacing.sm,
                AppSpacing.xs,
                AppSpacing.md,
              ),
              child: Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (_imagePath case final path?)
                    _Removable(
                      onRemove: () {
                        deleteAttachment(path);
                        setState(() => _imagePath = null);
                      },
                      child: PhotoThumb(path: path, size: 64),
                    ),
                  if (_audio case final audio?)
                    _Removable(
                      onRemove: () {
                        deleteAttachment(audio.path);
                        setState(() => _audio = null);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: c.card,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: AudioChip(
                          duration: audio.duration,
                          color: c.ink,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  constraints: const BoxConstraints(minHeight: 48),
                  decoration: BoxDecoration(
                    color: _recording ? c.overdueTint : c.stage,
                    borderRadius: BorderRadius.circular(AppRadii.banner + 6),
                    border: Border.all(color: _recording ? c.overdue : c.line),
                  ),
                  child: _recording
                      ? _RecordingRow(
                          elapsed: _elapsed,
                          max: _maxRecording,
                          onStop: _toggleRecording,
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            IconButton(
                              tooltip: l10n.assistantAddPhoto,
                              onPressed: _pickPhoto,
                              icon: Icon(
                                Icons.photo_camera_outlined,
                                color: c.muted,
                              ),
                            ),
                            Expanded(
                              child: TextField(
                                controller: _text,
                                minLines: 1,
                                maxLines: 5,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                inputFormatters: [
                                  LengthLimitingTextInputFormatter(2000),
                                ],
                                style: AppTypography.body(c.ink),
                                decoration: InputDecoration(
                                  hintText: l10n.assistantInputHint,
                                  hintStyle: AppTypography.body(c.muted),
                                  isDense: true,
                                  filled: false,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: AppSpacing.md + 2,
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: l10n.assistantRecord,
                              onPressed: _toggleRecording,
                              icon: Icon(
                                Icons.mic_none_rounded,
                                color: c.muted,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Semantics(
                button: true,
                enabled: canSend,
                label: l10n.assistantSend,
                child: ExcludeSemantics(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: canSend ? c.accent : c.card,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: canSend ? _send : null,
                      icon: Icon(
                        Icons.arrow_upward_rounded,
                        color: canSend ? c.onAccent : c.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The composer while recording: a red dot, the time and a Stop button.
class _RecordingRow extends StatelessWidget {
  const _RecordingRow({
    required this.elapsed,
    required this.max,
    required this.onStop,
  });

  final Duration elapsed;
  final Duration max;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.base),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: c.overdue, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.assistantRecording(
                      formatClip(elapsed),
                      formatClip(max),
                    ),
                    style: AppTypography.label(c.overdue),
                  ),
                  Text(
                    l10n.assistantRecordingHint,
                    style: AppTypography.caption(c.muted),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: l10n.assistantStopRecording,
            onPressed: onStop,
            icon: Icon(Icons.stop_circle_rounded, color: c.overdue, size: 32),
          ),
        ],
      ),
    );
  }
}

class _Removable extends StatelessWidget {
  const _Removable({required this.child, required this.onRemove});

  final Widget child;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: -8,
          right: -8,
          child: Material(
            color: c.ink,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onRemove,
              child: Semantics(
                button: true,
                label: context.l10n.assistantRemoveAttachment,
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(Icons.close, size: 14, color: c.surface),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
