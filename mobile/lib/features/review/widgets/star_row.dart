import 'package:flutter/material.dart';

import '../../../core/theme.dart';

/// Lima bintang yang bisa diketuk.
class StarRow extends StatelessWidget {
  const StarRow({
    super.key,
    required this.value,
    required this.onSelected,
    required this.keyPrefix,
  });

  final int value;
  final ValueChanged<int>? onSelected;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final select = onSelected;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var n = 1; n <= 5; n++)
          IconButton(
            key: Key('$keyPrefix-$n'),
            visualDensity: VisualDensity.compact,
            tooltip: '$n bintang',
            onPressed: select == null ? null : () => select(n),
            icon: Icon(
              n <= value ? Icons.star_rounded : Icons.star_outline_rounded,
              color: n <= value ? AppColors.accent : AppColors.textMuted,
              size: 28,
            ),
          ),
      ],
    );
  }
}
