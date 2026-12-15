import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';

import '../../../../core/widgets/design_system.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/entities/assistant_entities.dart';
import '../cubit/assistant_cubit.dart';
import '../cubit/assistant_state.dart';
import '../widgets/chat_bubble.dart';

/// Full-screen AutoCare assistant chat, opened from the shell's chat button.
class AssistantPage extends StatelessWidget {
  const AssistantPage({super.key, this.onClose});

  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: c.stage,
      appBar: AppBar(
        backgroundColor: c.stage,
        surfaceTintColor: Colors.transparent,
        leading: CloseButton(
          color: c.ink,
          onPressed: onClose ?? () => Navigator.of(context).maybePop(),
        ),
        title: Text(l10n.assistantTitle, style: AppTypography.h2(c.ink)),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: BlocBuilder<AssistantCubit, AssistantState>(
                builder: (context, state) => _Conversation(state: state),
              ),
            ),
            const _Composer(),
          ],
        ),
      ),
    );
  }
}

class _Conversation extends StatelessWidget {
  const _Conversation({required this.state});

  final AssistantState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AssistantCubit>();
    final l10n = context.l10n;
    final c = context.colors;
    final items = <Widget>[
      for (final m in state.messages)
        ChatBubble(
          key: ValueKey(m.id),
          message: m,
          onRetry: m.failure == null ? null : () => cubit.retry(m.id),
        ),
      if (state.messages.length == 1 && !state.typing)
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final s in [
              l10n.assistantSuggestNoise,
              l10n.assistantSuggestWarningLight,
              l10n.assistantSuggestNoStart,
            ])
              ActionChip(
                label: Text(s, style: AppTypography.label(c.accent)),
                backgroundColor: c.surface,
                side: BorderSide(color: c.line),
                shape: const StadiumBorder(),
                onPressed: () => cubit.send(text: s),
              ),
          ],
        ),
      if (state.typing) const TypingBubble(),
    ];
    // Reversed so the newest message sits at the bottom and new ones
    // scroll into view without a controller.
    return ListView.separated(
      reverse: true,
      padding: const EdgeInsets.all(AppSpacing.base),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (_, i) => items[items.length - 1 - i],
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
    final path =
        '${Directory.systemTemp.path}/engine_${DateTime.now().millisecondsSinceEpoch}.wav';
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
      if (file != null && mounted) setState(() => _imagePath = file.path);
    } on PlatformException {
      if (mounted) _toast(l10n.assistantPhotoFailed);
    }
  }

  bool get _hasContent =>
      _text.text.trim().isNotEmpty || _audio != null || _imagePath != null;

  void _send() {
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

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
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
                AppSpacing.sm,
                0,
                AppSpacing.sm,
                AppSpacing.sm,
              ),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (_imagePath case final path?)
                    _Removable(
                      onRemove: () => setState(() => _imagePath = null),
                      child: PhotoThumb(path: path, size: 56),
                    ),
                  if (_audio case final audio?)
                    _Removable(
                      onRemove: () => setState(() => _audio = null),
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
            children: [
              IconButton(
                tooltip: l10n.assistantAddPhoto,
                onPressed: _recording ? null : _pickPhoto,
                icon: Icon(Icons.photo_camera_outlined, color: c.muted),
              ),
              IconButton(
                tooltip: _recording
                    ? l10n.assistantStopRecording
                    : l10n.assistantRecord,
                onPressed: _toggleRecording,
                icon: Icon(
                  _recording ? Icons.stop_circle : Icons.mic_none,
                  color: _recording ? c.overdue : c.muted,
                ),
              ),
              Expanded(
                child: _recording
                    ? Semantics(
                        liveRegion: true,
                        child: Text(
                          l10n.assistantRecording(
                            formatClip(_elapsed),
                            formatClip(_maxRecording),
                          ),
                          style: AppTypography.label(c.overdue),
                        ),
                      )
                    : TextField(
                        controller: _text,
                        minLines: 1,
                        maxLines: 4,
                        textCapitalization: TextCapitalization.sentences,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(2000),
                        ],
                        style: AppTypography.body(c.ink),
                        decoration: InputDecoration(
                          hintText: l10n.assistantInputHint,
                          filled: true,
                          fillColor: c.stage,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.base,
                            vertical: AppSpacing.md,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadii.field),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
              ),
              IconButton(
                tooltip: l10n.assistantSend,
                onPressed: !typing && !_recording && _hasContent ? _send : null,
                icon: Icon(
                  Icons.send_rounded,
                  color: !typing && !_recording && _hasContent
                      ? c.accent
                      : c.line,
                ),
              ),
            ],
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
