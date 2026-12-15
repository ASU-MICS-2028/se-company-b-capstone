import 'package:flutter/material.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../l10n/failure_messages.dart';
import '../../../../l10n/l10n.dart';

class AccountDeletionDialog extends StatefulWidget {
  const AccountDeletionDialog({super.key, required this.onDelete});

  final Future<Result<void>> Function({
    required String password,
    required bool allowRestore,
  })
  onDelete;

  @override
  State<AccountDeletionDialog> createState() => _AccountDeletionDialogState();
}

class _AccountDeletionDialogState extends State<AccountDeletionDialog> {
  final _password = TextEditingController();
  bool _allowRestore = true;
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
    final result = await widget.onDelete(
      password: _password.text,
      allowRestore: _allowRestore,
    );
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
          title: Text(
            _allowRestore ? l10n.accountDeletionScheduled : l10n.accountDeleted,
          ),
          content: _allowRestore
              ? Text(l10n.accountDeletionScheduledBody)
              : null,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.authLogIn),
            ),
          ],
        ),
      );
    }

    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        scrollable: true,
        title: Text(l10n.accountDeleteData),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.accountDeleteDataBody),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.accountDeletionAllowRestore),
              subtitle: Text(
                _allowRestore
                    ? l10n.accountDeletionScheduledBody
                    : l10n.accountDeletionImmediateBody,
              ),
              value: _allowRestore,
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _allowRestore = value),
            ),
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
            onPressed: _busy || _password.text.isEmpty ? null : _submit,
            child: Text(
              _busy
                  ? l10n.accountDeletionSubmitting
                  : _allowRestore
                  ? l10n.accountDeletionSchedule
                  : l10n.accountDeletionImmediate,
            ),
          ),
        ],
      ),
    );
  }
}
