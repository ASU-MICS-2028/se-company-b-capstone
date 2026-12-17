import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/widgets/design_system.dart';
import '../../../../l10n/l10n.dart';

/// "Send a new code" that counts down first, matching the API's 60 s wait between codes.
class ResendButton extends StatefulWidget {
  const ResendButton({super.key, required this.onResend, this.seconds = 60});

  /// Returns the seconds to wait before the next resend.
  final Future<int?> Function() onResend;
  final int seconds;

  @override
  State<ResendButton> createState() => _ResendButtonState();
}

class _ResendButtonState extends State<ResendButton> {
  Timer? _timer;
  late int _left = widget.seconds;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _start(widget.seconds);
  }

  void _start(int seconds) {
    _timer?.cancel();
    setState(() => _left = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_left <= 1) t.cancel();
      if (mounted) setState(() => _left -= 1);
    });
  }

  Future<void> _resend() async {
    setState(() => _sending = true);
    final wait = await widget.onResend();
    if (!mounted) return;
    setState(() => _sending = false);
    if (wait != null) _start(wait);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final waiting = _left > 0;
    return TextButton(
      key: const Key('resend_code_button'),
      onPressed: waiting || _sending ? null : _resend,
      child: Text(
        waiting
            ? context.l10n.authResendCodeIn(_left)
            : context.l10n.authResendCode,
        style: AppTypography.label(waiting ? c.muted : c.accent),
      ),
    );
  }
}
