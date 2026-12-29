import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/ui/skeleton.dart';
import '../moderation/ban_rules.dart';
import '../moderation/moderation_providers.dart';
import '../moderation/moderation_repository.dart';
import 'admin_rules.dart';

class AdminLogsTab extends ConsumerStatefulWidget {
  const AdminLogsTab({super.key});

  @override
  ConsumerState<AdminLogsTab> createState() => _AdminLogsTabState();
}

class _AdminLogsTabState extends ConsumerState<AdminLogsTab> {
  List<ModerationLog>? _logs;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await ref
          .read(moderationRepositoryProvider)
          .listLogs(limit: kAdminLogLimit);
      if (!mounted) return;
      setState(() {
        _logs = rows;
        _failed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final logs = _logs;
    if (_failed) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Log gagal dimuat.',
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _load,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }
    if (logs == null) return const SkeletonList();
    if (logs.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada tindakan moderasi.',
          style: TextStyle(color: AppColors.textMuted),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: logs.length,
        itemBuilder: (context, index) {
          final log = logs[index];
          final detail = moderationLogDetail(log.action, log.amount);
          final reason = log.reason;
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      style: const TextStyle(fontSize: 13),
                      children: [
                        TextSpan(
                          text: log.actorName ?? 'Akun terhapus',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.accent,
                          ),
                        ),
                        TextSpan(
                          text: ' ${moderationActionLabel(log.action)} ',
                        ),
                        TextSpan(
                          text: log.targetName ?? 'tamu/akun terhapus',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (detail.isNotEmpty) TextSpan(text: ' · $detail'),
                      ],
                    ),
                  ),
                  if (reason != null && reason.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Alasan: $reason',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    formatWibDateTime(log.createdAt),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textDim,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
