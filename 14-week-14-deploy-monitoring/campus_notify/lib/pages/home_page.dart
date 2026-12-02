import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../routes.dart';
import '../features/notes/presentation/page/note_page.dart';
import '../services/beta_feedback_analytics.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key, this.onSendBetaFeedback});

  final Future<void> Function(BetaFeedbackOutcome)? onSendBetaFeedback;

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  bool _sendingFeedback = false;

  Future<void> _sendFeedback() async {
    setState(() => _sendingFeedback = true);
    try {
      final outcome = await showDialog<BetaFeedbackOutcome>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Bagaimana alur utama aplikasi?'),
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Text(
                'Hanya kategori pilihan yang dikirim untuk evaluasi beta. '
                'Jangan sertakan data pribadi.',
              ),
            ),
            SimpleDialogOption(
              onPressed: () =>
                  Navigator.pop(context, BetaFeedbackOutcome.success),
              child: const Text('Alur berjalan baik'),
            ),
            SimpleDialogOption(
              onPressed: () =>
                  Navigator.pop(context, BetaFeedbackOutcome.issue),
              child: const Text('Ada kendala'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
          ],
        ),
      );
      if (outcome == null || !mounted) return;
      await widget.onSendBetaFeedback!(outcome);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Feedback dicatat untuk dikirim.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Feedback belum tercatat. Coba lagi.')),
      );
    } finally {
      if (mounted) setState(() => _sendingFeedback = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus Notify')),
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.check_circle_outline,
                  size: 72,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 20),
                const Text(
                  'Login berhasil',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Selamat datang di Campus Notify',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 16),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: 220,
                  height: 45,
                  child: FilledButton.icon(
                    onPressed: () => context.push(chatRoute),
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Chat dengan AI'),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const NotesScreen(),
                    ),
                  ),
                  icon: const Icon(Icons.notes),
                  label: const Text('Catatan offline'),
                ),
                if (widget.onSendBetaFeedback != null)
                  OutlinedButton.icon(
                    onPressed: _sendingFeedback ? null : _sendFeedback,
                    icon: const Icon(Icons.feedback_outlined),
                    label: const Text('Kirim feedback beta'),
                  ),
                SizedBox(
                  width: 160,
                  height: 45,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      ref.read(authStateProvider.notifier).logout();
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text('Logout'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
