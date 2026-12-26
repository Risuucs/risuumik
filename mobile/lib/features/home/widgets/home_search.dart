import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../explore/explore_controller.dart';

/// Kolom cari di Beranda; hasilnya ditampilkan di tab Explore.
class HomeSearch extends ConsumerStatefulWidget {
  const HomeSearch({super.key});

  @override
  ConsumerState<HomeSearch> createState() => _HomeSearchState();
}

class _HomeSearchState extends ConsumerState<HomeSearch> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit(String value) {
    final query = value.trim();
    if (query.isEmpty) return;
    ref.read(exploreQueryProvider.notifier).setQuery(query);
    _text.clear();
    context.go('/explore');
  }

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: const BorderSide(color: AppColors.border),
    );
    return TextField(
      key: const Key('cari-beranda'),
      controller: _text,
      onSubmitted: _submit,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Cari Komik Di Sini',
        prefixIcon: const Icon(Icons.search_rounded),
        filled: true,
        fillColor: AppColors.card,
        isDense: true,
        border: border,
        enabledBorder: border,
      ),
    );
  }
}
