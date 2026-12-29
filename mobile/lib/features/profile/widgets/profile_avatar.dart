import 'package:flutter/material.dart';

import '../../../core/ui/user_avatar.dart';
import '../profile.dart';

/// Foto profil sendiri; jatuh ke huruf awal bila tidak ada atau gagal dimuat.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.profile, this.size = 80});

  final Profile profile;
  final double size;

  @override
  Widget build(BuildContext context) => UserAvatar(
      name: profile.username, url: profile.avatarUrl, size: size);
}
