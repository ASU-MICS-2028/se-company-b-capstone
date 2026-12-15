import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/widgets/design_system.dart';
import '../../../../l10n/failure_messages.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/entities/assistant_entities.dart';

/// `0:07`.
String formatClip(Duration d) =>
    '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

/// One chat bubble: the driver's on the right in accent, the assistant's on
/// the left on a surface card. A failed send shows the reason and Retry.
class ChatBubble extends StatelessWidget {
  const ChatBubble({super.key, required this.message, this.onRetry});

  final ChatMessage message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final mine = message.role == ChatRole.user;
    final text = message.role == ChatRole.greeting
        ? l10n.assistantGreeting
        : message.text;
    final fg = mine ? c.onAccent : c.ink;
    const corner = Radius.circular(AppRadii.lg);

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.8,
        ),
        child: Column(
          crossAxisAlignment: mine
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: mine ? c.accent : c.surface,
                borderRadius: BorderRadius.only(
                  topLeft: corner,
                  topRight: corner,
                  bottomLeft: mine
                      ? corner
                      : const Radius.circular(AppRadii.xs),
                  bottomRight: mine
                      ? const Radius.circular(AppRadii.xs)
                      : corner,
                ),
                boxShadow: mine ? null : AppShadows.card,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (message.imagePath case final path?)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: PhotoThumb(path: path, size: 160),
                    ),
                  if (message.audio case final audio?)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: AudioChip(duration: audio.duration, color: fg),
                    ),
                  if (text.isNotEmpty)
                    Text(text, style: AppTypography.body(fg)),
                ],
              ),
            ),
            if (message.sound case final sound?) ...[
              const SizedBox(height: AppSpacing.sm),
              SoundMatchCard(sound: sound),
            ],
            if (message.failure case final failure?)
              _FailedRow(failure: failure, onRetry: onRetry),
          ],
        ),
      ),
    );
  }
}

class _FailedRow extends StatelessWidget {
  const _FailedRow({required this.failure, this.onRetry});

  final Failure failure;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final reason = switch (failure) {
      NetworkFailure() => l10n.assistantOffline,
      ServerFailure(statusCode: 413) => l10n.assistantTooLarge,
      ServerFailure(statusCode: 503) => l10n.assistantUnavailable,
      ValidationFailure(code: 'attachment_missing') =>
        l10n.assistantAttachmentMissing,
      _ => failureMessage(l10n, failure),
    };
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 16, color: c.overdue),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(reason, style: AppTypography.caption(c.overdue)),
          ),
          TextButton(onPressed: onRetry, child: Text(l10n.commonRetry)),
        ],
      ),
    );
  }
}

/// "Sound match": the model's best guess for a recorded engine sound.
class SoundMatchCard extends StatelessWidget {
  const SoundMatchCard({super.key, required this.sound});

  final SoundMatch sound;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final percent = (sound.confidence * 100).round().clamp(0, 100);
    // Model labels are snake_case ids, e.g. `worn_belt` → "Worn belt".
    final raw = sound.label.replaceAll('_', ' ').trim();
    final label = raw.isEmpty ? raw : raw[0].toUpperCase() + raw.substring(1);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.graphic_eq, size: 16, color: c.accent),
              const SizedBox(width: AppSpacing.xs),
              Text(
                context.l10n.assistantSoundMatch.toUpperCase(),
                style: AppTypography.overline(c.muted),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: Text(label, style: AppTypography.label(c.ink))),
              const SizedBox(width: AppSpacing.sm),
              Text('$percent%', style: AppTypography.label(c.accent)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            width: 160,
            child: LinearProgressIndicator(
              value: percent / 100,
              color: c.accent,
              backgroundColor: c.line,
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
          ),
        ],
      ),
    );
  }
}

/// A recorded clip, shown by length only (no player).
class AudioChip extends StatelessWidget {
  const AudioChip({super.key, required this.duration, required this.color});

  final Duration duration;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.graphic_eq, size: 18, color: color),
        const SizedBox(width: AppSpacing.xs),
        Text(
          context.l10n.assistantEngineSound(formatClip(duration)),
          style: AppTypography.small(color),
        ),
      ],
    );
  }
}

class PhotoThumb extends StatelessWidget {
  const PhotoThumb({super.key, required this.path, required this.size});

  final String path;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: context.l10n.assistantPhoto,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: Image.file(
          File(path),
          width: size,
          height: size,
          fit: BoxFit.cover,
          cacheWidth: (size * 3).round(),
          errorBuilder: (_, _, _) => SizedBox.square(
            dimension: size,
            child: Icon(
              Icons.broken_image_outlined,
              color: context.colors.muted,
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown while the assistant works on a reply.
class TypingBubble extends StatelessWidget {
  const TypingBubble({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          boxShadow: AppShadows.card,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: c.accent),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              context.l10n.assistantTyping,
              style: AppTypography.small(c.muted),
            ),
          ],
        ),
      ),
    );
  }
}
