import 'package:flutter/material.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../l10n/failure_messages.dart';
import '../../../../l10n/l10n.dart';

class AccountDeletionDialog extends StatefulWidget {
  const AccountDeletionDialog({super.key, required this.onDelete});

  final Future<Result<void>> Function({required String password}) onDelete;

  @override
  State<AccountDeletionDialog> createState() => _AccountDeletionDialogState();
}

class _AccountDeletionDialogState extends State<AccountDeletionDialog> {
  final _password = TextEditingController();
  bool _busy = false;
  bool _done = false;
  Failure? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.onDelete(password: _password.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      switch (result) {
        case Success():
          _done = true;
          _password.clear();
        case Err(:final failure):
          _error = failure;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (_done) {
      return PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text(l10n.accountDeleted),
          content: Text(l10n.accountDeletedBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.commonOk),
            ),
          ],
        ),
      );
    }

    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        scrollable: true,
        title: Text(l10n.accountDeletionTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.accountDeleteDataBody),
            const SizedBox(height: 16),
            TextField(
              controller: _password,
              enabled: !_busy,
              obscureText: true,
              decoration: InputDecoration(labelText: l10n.authPassword),
              onChanged: (_) => setState(() => _error = null),
            ),
            if (_error case final failure?)
              Text(
                failureMessage(l10n, failure),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: _busy || _password.text.isEmpty ? null : _submit,
            child: Text(
              _busy
                  ? l10n.accountDeletionSubmitting
                  : l10n.accountDeletionImmediate,
            ),
          ),
        ],
      ),
    );
  }
}
