import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_version.dart';
import '../adapters/configurable_html_adapter.dart';
import '../providers.dart';
import 'source_image.dart';

/// Sampul komik dengan header sumbernya. Pakai ini untuk semua sampul.
class CoverImage extends ConsumerWidget {
  const CoverImage({super.key, required this.sourceId, required this.url});

  final String sourceId;
  final Uri url;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = ref
        .watch(allAdaptersProvider)
        .where((a) => a.id == sourceId)
        .firstOrNull;
    return SourceImage(
      url: url,
      headers: {
        'User-Agent': 'RisuuMik/$kAppVersion',
        // Referer dan header lain dari config sumber impor.
        if (source is ConfigurableHtmlAdapter) ...source.imageHeaders,
      },
    );
  }
}
