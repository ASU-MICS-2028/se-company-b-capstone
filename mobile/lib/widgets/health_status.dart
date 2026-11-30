import 'package:flutter/material.dart';

import '../api/health_service.dart';

class HealthStatus extends StatefulWidget {
  const HealthStatus({super.key, this.loadHealth});

  final HealthLoader? loadHealth;

  @override
  State<HealthStatus> createState() => _HealthStatusState();
}

class _HealthStatusState extends State<HealthStatus> {
  HealthInfo? _health;
  bool _error = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final loader = widget.loadHealth ?? fetchApiHealth;
      final result = await loader();
      if (!mounted) return;
      setState(() {
        _health = result;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _health = null;
        _error = true;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Text('API: checking…');
    }
    if (_error || _health == null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('API: unreachable'),
          const SizedBox(width: 12),
          TextButton(onPressed: _check, child: const Text('Retry')),
        ],
      );
    }
    return Text(
      'API: ${_health!.status} · DB: ${_health!.db} · v${_health!.version}',
    );
  }
}
