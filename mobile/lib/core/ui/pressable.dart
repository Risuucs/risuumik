import 'package:flutter/material.dart';

/// Mengecil sedikit saat ditekan, padanan `.lift:active` di web. Ketukan tetap
/// ditangani [child].
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child});

  final Widget child;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  Offset? _start;

  void _release() {
    if (_start != null) setState(() => _start = null);
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) => setState(() => _start = e.position),
      // Sentuhan yang menjadi gulir bukan tekanan.
      onPointerMove: (e) {
        final start = _start;
        if (start != null && (e.position - start).distance > 12) _release();
      },
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      child: AnimatedScale(
        scale: _start != null && !still ? 0.97 : 1,
        duration: const Duration(milliseconds: 100),
        child: widget.child,
      ),
    );
  }
}
