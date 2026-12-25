import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../profile.dart';

/// Foto bulat; jatuh ke huruf awal bila tidak ada atau gagal dimuat.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.profile, this.size = 80});

  final Profile profile;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = Container(
      color: AppColors.primary,
      alignment: Alignment.center,
      child: Text(profile.initial,
          style: TextStyle(fontSize: size * 0.4, color: AppColors.text)),
    );
    final url = profile.avatarUrl;
    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: url == null
            ? initial
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => initial,
              ),
      ),
    );
  }
}
