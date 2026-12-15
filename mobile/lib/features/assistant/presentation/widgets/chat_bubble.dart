import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/widgets/design_system.dart';
import '../../../../l10n/failure_messages.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/entities/assistant_entities.dart';
import 'autocare_mascot_fab.dart';

/// `0:07`.
String formatClip(Duration d) =>
    '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

const _mascotAsset = 'assets/images/autocare-mascot-body.png';

/// One chat bubble. The driver's sit on the right in accent; the assistant's
/// sit on the left beside the mascot, with the urgency label, the formatted
/// reply, the sound match and a "Find a mechanic" button when it applies.
class ChatBubble extends StatelessWidget {
  const ChatBubble({
    super.key,
    required this.message,
    this.onRetry,
    this.onFindMechanic,
  });

  final ChatMessage message;
  final VoidCallback? onRetry;
  final VoidCallback? onFindMechanic;

  @override
  Widget build(BuildContext context) {
    return message.role == ChatRole.user
        ? _UserBubble(message: message, onRetry: onRetry)
        : _AssistantBubble(message: message, onFindMechanic: onFindMechanic);
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.message, this.onRetry});

  final ChatMessage message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const corner = Radius.circular(AppRadii.banner);
    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.base,
                vertical: AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: message.failure == null
                    ? c.accent
                    : c.accent.withValues(alpha: 0.6),
                borderRadius: const BorderRadius.only(
                  topLeft: corner,
                  topRight: corner,
                  bottomLeft: corner,
                  bottomRight: Radius.circular(AppRadii.xs),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (message.imagePath case final path?)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: message.text.isEmpty && message.audio == null
                            ? 0
                            : AppSpacing.sm,
                      ),
                      child: PhotoThumb(path: path, size: 180),
                    ),
                  if (message.audio case final audio?)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: message.text.isEmpty ? 0 : AppSpacing.sm,
                      ),
                      child: AudioChip(
                        duration: audio.duration,
                        color: c.onAccent,
                      ),
                    ),
                  if (message.text.isNotEmpty)
                    Text(message.text, style: AppTypography.body(c.onAccent)),
                ],
              ),
            ),
            if (message.failure case final failure?)
              _FailedRow(failure: failure, onRetry: onRetry),
          ],
        ),
      ),
    );
  }
}

class _AssistantBubble extends StatelessWidget {
  const _AssistantBubble({required this.message, this.onFindMechanic});

  final ChatMessage message;
  final VoidCallback? onFindMechanic;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final text = message.role == ChatRole.greeting
        ? l10n.assistantGreeting
        : message.text;
    const corner = Radius.circular(AppRadii.banner);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const MascotAvatar(size: 32),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: const BorderRadius.only(
                      topLeft: corner,
                      topRight: corner,
                      bottomRight: corner,
                      bottomLeft: Radius.circular(AppRadii.xs),
                    ),
                    boxShadow: AppShadows.card,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (message.urgency != Urgency.none)
                        UrgencyBanner(urgency: message.urgency),
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.base),
                        child: SelectionArea(
                          child: ReplyText(text: text, color: c.ink),
                        ),
                      ),
                      if (message.findMechanic && onFindMechanic != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.base,
                            0,
                            AppSpacing.base,
                            AppSpacing.base,
                          ),
                          child: OutlinedButton.icon(
                            onPressed: onFindMechanic,
                            icon: const Icon(Icons.build_circle_outlined),
                            label: Text(l10n.assistantFindMechanic),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: c.accent,
                              side: BorderSide(color: c.accent),
                              minimumSize: const Size.fromHeight(44),
                              shape: const StadiumBorder(),
                              textStyle: AppTypography.label(c.accent),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (message.sound case final sound?) ...[
                  const SizedBox(height: AppSpacing.sm),
                  SoundMatchCard(sound: sound),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The verdict strip across the top of a reply: words and an icon, never
/// colour alone (NFR-04).
class UrgencyBanner extends StatelessWidget {
  const UrgencyBanner({super.key, required this.urgency});

  final Urgency urgency;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final (fg, bg, icon, label) = switch (urgency) {
      Urgency.stop => (
        c.overdue,
        c.overdueTint,
        Icons.dangerous_rounded,
        l10n.assistantUrgencyStop,
      ),
      Urgency.soon => (
        c.warn,
        c.warnTint,
        Icons.warning_amber_rounded,
        l10n.assistantUrgencySoon,
      ),
      _ => (
        c.ok,
        c.okTint,
        Icons.check_circle_rounded,
        l10n.assistantUrgencySafe,
      ),
    };
    return Container(
      color: bg,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.base,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              label,
              style: AppTypography.label(
                fg,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// One line of a reply.
sealed class ReplyLine {
  const ReplyLine(this.text);
  final String text;
}

class ReplyParagraph extends ReplyLine {
  const ReplyParagraph(super.text);
}

/// `- item`, `* item`, `• item`, or `1. item` ([number] set).
class ReplyBullet extends ReplyLine {
  const ReplyBullet(super.text, {this.number});
  final String? number;
}

/// `# Heading` lines, shown bold. The prompt asks for none; this is a guard.
class ReplyHeading extends ReplyLine {
  const ReplyHeading(super.text);
}

final _bullet = RegExp(r'^\s*[-*•]\s+(.*)$');
final _numbered = RegExp(r'^\s*(\d{1,2})[.)]\s+(.*)$');
final _heading = RegExp(r'^\s*#{1,6}\s+(.*)$');

/// Splits a reply into paragraphs, bullets and headings. Blank lines only
/// separate; they are dropped.
List<ReplyLine> parseReply(String text) => [
  for (final raw in text.split('\n'))
    if (raw.trim().isNotEmpty)
      if (_heading.firstMatch(raw) case final m?)
        ReplyHeading(m.group(1)!.trim())
      else if (_numbered.firstMatch(raw) case final m?)
        ReplyBullet(m.group(2)!.trim(), number: m.group(1))
      else if (_bullet.firstMatch(raw) case final m?)
        ReplyBullet(m.group(1)!.trim())
      else
        ReplyParagraph(raw.trim()),
];

/// `**bold**` runs as spans. An unpaired `**` stays as typed.
List<TextSpan> boldSpans(String text, TextStyle bold) {
  final parts = text.split('**');
  if (parts.length.isEven) {
    // Odd number of markers: the last one has no partner.
    parts[parts.length - 2] += '**${parts.removeLast()}';
  }
  return [
    for (var i = 0; i < parts.length; i++)
      if (parts[i].isNotEmpty)
        TextSpan(text: parts[i], style: i.isOdd ? bold : null),
  ];
}

/// A reply formatted for a phone: paragraphs, bullet and numbered lines, and
/// bold words.
class ReplyText extends StatelessWidget {
  const ReplyText({super.key, required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final base = AppTypography.body(color);
    final bold = base.copyWith(fontWeight: FontWeight.w700);
    final lines = parseReply(text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < lines.length; i++)
          Padding(
            padding: EdgeInsets.only(
              top: i == 0
                  ? 0
                  : lines[i] is ReplyBullet && lines[i - 1] is ReplyBullet
                  ? AppSpacing.xs
                  : AppSpacing.md,
            ),
            child: switch (lines[i]) {
              ReplyHeading(:final text) => Text.rich(
                TextSpan(children: boldSpans(text, bold)),
                style: bold,
              ),
              ReplyBullet(:final text, :final number) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 22,
                    child: number == null
                        ? Padding(
                            padding: const EdgeInsets.only(top: 8, left: 4),
                            child: Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: c.accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          )
                        : Text(
                            '$number.',
                            style: AppTypography.label(c.accent),
                          ),
                  ),
                  Expanded(
                    child: Text.rich(
                      TextSpan(children: boldSpans(text, bold)),
                      style: base,
                    ),
                  ),
                ],
              ),
              ReplyParagraph(:final text) => Text.rich(
                TextSpan(children: boldSpans(text, bold)),
                style: base,
              ),
            },
          ),
      ],
    );
  }
}

/// The spanner's face in a circle.
class MascotAvatar extends StatelessWidget {
  const MascotAvatar({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: c.card,
          shape: BoxShape.circle,
          border: Border.all(color: c.line),
        ),
        clipBehavior: Clip.antiAlias,
        padding: EdgeInsets.only(top: size * 0.12),
        child: Image.asset(
          _mascotAsset,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          errorBuilder: (_, _, _) =>
              Icon(Icons.build_rounded, size: size * 0.55, color: c.accent),
        ),
      ),
    );
  }
}

/// The whole spanner, for the welcome state.
class MascotFigure extends StatelessWidget {
  const MascotFigure({super.key, required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Image.asset(
      _mascotAsset,
      height: height,
      errorBuilder: (_, _, _) => Icon(
        Icons.build_circle_rounded,
        size: height * 0.6,
        color: context.colors.accent,
      ),
    ),
  );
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
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: c.surface, shape: BoxShape.circle),
            child: Icon(Icons.graphic_eq, size: 20, color: c.accent),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.l10n.assistantSoundMatch.toUpperCase(),
                  style: AppTypography.overline(c.muted),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Row(
                  children: [
                    Expanded(
                      child: Text(label, style: AppTypography.label(c.ink)),
                    ),
                    Text('$percent%', style: AppTypography.label(c.accent)),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                LinearProgressIndicator(
                  value: percent / 100,
                  minHeight: 6,
                  color: c.accent,
                  backgroundColor: c.line,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
              ],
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

/// Three bouncing dots beside the mascot while a reply is on its way.
/// Still when animations are off (system setting or widget tests).
class TypingBubble extends StatefulWidget {
  const TypingBubble({super.key});

  @override
  State<TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<TypingBubble>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still =
        !AutoCareMascotFab.animate ||
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (still) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      label: context.l10n.assistantTyping,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const MascotAvatar(size: 32),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.base,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(AppRadii.banner),
              boxShadow: AppShadows.card,
            ),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 3; i++)
                    Padding(
                      padding: EdgeInsets.only(left: i == 0 ? 0 : 5),
                      child: Transform.translate(
                        offset: Offset(0, -4 * _bounce(_controller.value, i)),
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: c.accent.withValues(
                              alpha: 0.4 + 0.6 * _bounce(_controller.value, i),
                            ),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 0..1..0 over the first half of the cycle for dot [i], each dot a
  /// sixth of a cycle behind the last; rests for the second half.
  static double _bounce(double t, int i) {
    final phase = (t - i / 6) % 1.0;
    return phase < 0.5 ? math.sin(phase * 2 * math.pi) : 0;
  }
}
