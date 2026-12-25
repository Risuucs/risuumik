import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../profile.dart';

class PetSummaryCard extends StatelessWidget {
  const PetSummaryCard({super.key, required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        key: const Key('kartu-pet'),
        leading: ClipOval(
          child: Image.asset('assets/images/risuumik_logo.jpg',
              width: 44, height: 44, fit: BoxFit.cover),
        ),
        title: Text(profile.petName),
        subtitle: Text('Lvl. ${profile.petLevel}',
            style: const TextStyle(color: AppColors.accent)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/profil/pet'),
      ),
    );
  }
}
