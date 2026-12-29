import 'package:flutter/material.dart';

import '../theme.dart';

/// Foto bulat; huruf awal bila tidak ada atau gagal dimuat. URL milik user
/// lain harus disaring `safeAvatarUrl` oleh pemanggil.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.url, this.size = 40});

  final String name;
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial = Container(
      color: AppColors.primary,
      alignment: Alignment.center,
      child: Text(
        trimmed.isEmpty
            ? '?'
            : String.fromCharCode(trimmed.runes.first).toUpperCase(),
        style: TextStyle(fontSize: size * 0.4, color: AppColors.text),
      ),
    );
    final source = url;
    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: source == null
            ? initial
            : Image.network(
                source,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => initial,
              ),
      ),
    );
  }
}
