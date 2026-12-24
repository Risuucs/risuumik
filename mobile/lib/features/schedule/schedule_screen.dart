import 'package:flutter/material.dart';

import '../../core/empty_state.dart';
import '../../core/theme.dart';
import '../../core/wib.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  static const _dayNames = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];

  DateTime _selected = todayWib(DateTime.now());
  bool _favoritesOnly = false;

  @override
  Widget build(BuildContext context) {
    final week = weekOf(DateTime.now());
    return Scaffold(
      appBar: AppBar(title: const Text('Jadwal')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                for (var i = 0; i < week.length; i++)
                  Expanded(child: _day(_dayNames[i], week[i])),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Semua')),
              ButtonSegment(value: true, label: Text('Favorit')),
            ],
            selected: {_favoritesOnly},
            onSelectionChanged: (v) => setState(() => _favoritesOnly = v.first),
          ),
          const Expanded(
            child: EmptyState(
              icon: Icons.calendar_month_rounded,
              message: 'Belum ada jadwal',
            ),
          ),
        ],
      ),
    );
  }

  Widget _day(String name, DateTime date) {
    final active = date == _selected;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Material(
        color: active ? AppColors.primary : AppColors.card,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _selected = date),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                Text(name, style: const TextStyle(fontSize: 12)),
                Text('${date.day}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
