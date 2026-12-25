import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_version.dart';
import '../auth/auth_messages.dart';
import '../auth/leave_on_account_change.dart';
import '../auth/providers.dart';
import 'bug_report_repository.dart';

class ReportScreen extends ConsumerWidget {
  const ReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    leaveOnAccountChange(context, ref);
    final userId = ref.watch(userIdProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Lapor Kendala')),
      body: userId == null
          ? const SizedBox.shrink()
          : _ReportForm(key: ValueKey(userId), userId: userId),
    );
  }
}

class _ReportForm extends ConsumerStatefulWidget {
  const _ReportForm({super.key, required this.userId});

  final String userId;

  @override
  ConsumerState<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends ConsumerState<_ReportForm> {
  final _description = TextEditingController();
  String _category = kReportCategories.first.id;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    final invalid = validateReport(_description.text);
    setState(() {
      _error = invalid;
      _busy = invalid == null;
    });
    if (invalid != null) return;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      await ref
          .read(bugReportRepositoryProvider)
          .send(
            userId: widget.userId,
            category: _category,
            description: _description.text.trim(),
            appVersion: kAppVersion,
          )
          .timeout(kRequestTimeout);
      if (!mounted) return;
      router.pop();
      messenger.showSnackBar(
          const SnackBar(content: Text('Laporan terkirim. Terima kasih.')));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = reportErrorMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Kategori'),
          const SizedBox(height: 8),
          Wrap(
            key: const Key('lapor-kategori'),
            spacing: 8,
            children: [
              for (final c in kReportCategories)
                ChoiceChip(
                  key: Key('kategori-${c.id}'),
                  label: Text(c.label),
                  selected: _category == c.id,
                  onSelected:
                      _busy ? null : (_) => setState(() => _category = c.id),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('lapor-deskripsi'),
            controller: _description,
            readOnly: _busy,
            minLines: 5,
            maxLines: 10,
            decoration: const InputDecoration(
              labelText: 'Ceritakan kendalanya',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('lapor-kirim'),
            onPressed: _busy ? null : _send,
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
  }
}
