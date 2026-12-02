import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'firebase_options.dart';
import 'main.dart' show configureCrashlyticsHandlers;
import 'services/telemetry_probe.dart';

/// Separate entry point: never used by the normal app or release workflow.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const confirmedTestDevice = bool.fromEnvironment('TELEMETRY_TEST_DEVICE');
  if (!confirmedTestDevice ||
      kReleaseMode ||
      kIsWeb ||
      defaultTargetPlatform != TargetPlatform.android) {
    throw UnsupportedError(
      'Telemetry testing requires an opted-in Android test device '
      'and a debug/profile build.',
    );
  }
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  configureCrashlyticsHandlers(FirebaseCrashlytics.instance);
  runApp(const MaterialApp(home: _TelemetryTestPage()));
}

class _TelemetryTestPage extends StatefulWidget {
  const _TelemetryTestPage();

  @override
  State<_TelemetryTestPage> createState() => _TelemetryTestPageState();
}

class _TelemetryTestPageState extends State<_TelemetryTestPage> {
  bool _sending = false;
  String _status = 'Khusus perangkat uji. Periksa hasil di dashboard Firebase.';

  Future<void> _send() async {
    setState(() => _sending = true);
    try {
      await TelemetryProbe(
        FirebaseAnalytics.instance,
        FirebaseCrashlytics.instance,
      ).send();
      if (!mounted) return;
      setState(() {
        _status =
            'Pemanggilan SDK selesai. Penerimaan dashboard belum terbukti.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _status = 'Pemanggilan SDK gagal. Periksa konfigurasi uji.',
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _fatal() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Uji crash fatal pada perangkat uji?'),
        content: const Text(
          'Aplikasi akan ditutup paksa. Buka kembali aplikasi setelah crash '
          'untuk mengirim laporan. Jangan gunakan pada perangkat pengguna.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Picu crash uji'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      FirebaseCrashlytics.instance.crash();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Uji telemetry internal')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(_status),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _sending ? null : _send,
              child: const Text('Kirim event dan satu non-fatal uji'),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _sending ? null : _fatal,
              child: const Text('Uji crash fatal (menutup aplikasi)'),
            ),
          ],
        ),
      ),
    );
  }
}
