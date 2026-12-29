import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import 'announcement_rules.dart';

/// Dapat di-override di tes agar popup tidak menghalangi tes fitur lain.
final announcementEnabledProvider = Provider<bool>((ref) => true);

/// Status in-memory: muncul sekali per buka aplikasi.
class AnnouncementShownController extends Notifier<bool> {
  @override
  bool build() => false;

  void markShown() => state = true;
}

final announcementShownProvider =
    NotifierProvider<AnnouncementShownController, bool>(
  AnnouncementShownController.new,
);

/// Menampilkan popup Pengumuman sekali per buka aplikasi pada layar tab utama.
Future<void> maybeShowAnnouncement(BuildContext context, WidgetRef ref) async {
  if (!ref.read(announcementEnabledProvider)) return;
  if (ref.read(announcementShownProvider)) return;
  if (!context.mounted) return;

  final path = GoRouterState.of(context).uri.path;
  if (isAnnouncementExcluded(path)) return;

  ref.read(announcementShownProvider.notifier).markShown();
  final goToReviews = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      key: const Key('announcement-dialog'),
      title: const Row(
        children: [
          Icon(Icons.campaign_outlined, color: AppColors.accent),
          SizedBox(width: 8),
          Text('Pengumuman'),
        ],
      ),
      content: const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(kAnnouncementMessage1),
          SizedBox(height: 12),
          Text(
            kAnnouncementMessage2,
            style: TextStyle(color: AppColors.textMuted),
          ),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('announcement-ke-ulasan'),
          onPressed: () => Navigator.pop(dialog, true),
          child: const Text('Ke Komunitas > Ulasan'),
        ),
        FilledButton(
          key: const Key('announcement-mengerti'),
          onPressed: () => Navigator.pop(dialog, false),
          child: const Text('Mengerti'),
        ),
      ],
    ),
  );
  if (goToReviews == true && context.mounted) {
    context.push('/komunitas?tab=ulasan');
  }
}
