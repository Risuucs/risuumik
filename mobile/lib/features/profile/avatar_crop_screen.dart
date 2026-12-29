import 'package:flutter/material.dart';

import '../../core/theme.dart';
import 'avatar_image.dart';
import 'crop.dart';

/// Crop 1:1 manual. Ditutup dengan [Crop] terpilih, atau null bila batal.
class AvatarCropScreen extends StatefulWidget {
  const AvatarCropScreen({super.key, required this.source});

  final AvatarSource source;

  @override
  State<AvatarCropScreen> createState() => _AvatarCropState();
}

class _AvatarCropState extends State<AvatarCropScreen> {
  var _crop = kStartCrop;

  /// Skala gestur sebelumnya; `details.scale` bersifat kumulatif.
  var _scale = 1.0;

  void _gesture(ScaleUpdateDetails details, double side) {
    final ratio = details.scale / _scale;
    _scale = details.scale;
    final shift = details.focalPointDelta / side;
    setState(() {
      _crop = zoomAt(
        widget.source.width,
        widget.source.height,
        (zoom: _crop.zoom, x: _crop.x + shift.dx, y: _crop.y + shift.dy),
        _crop.zoom * ratio,
        atX: details.localFocalPoint.dx / side - 0.5,
        atY: details.localFocalPoint.dy / side - 0.5,
      );
    });
  }

  Widget _frame(double side) {
    final (:image, :width, :height) = widget.source;
    final shown = shownSize(width, height, _crop.zoom);
    return GestureDetector(
      key: const Key('area-crop'),
      onScaleStart: (_) => _scale = 1,
      onScaleUpdate: (details) => _gesture(details, side),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(kControlRadius),
        child: SizedBox.square(
          dimension: side,
          child: Stack(
            children: [
              Positioned(
                left: (0.5 + _crop.x - shown.width / 2) * side,
                top: (0.5 + _crop.y - shown.height / 2) * side,
                width: shown.width * side,
                height: shown.height * side,
                child: Image.memory(image,
                    fit: BoxFit.fill, gaplessPlayback: true),
              ),
              const Positioned.fill(
                child: IgnorePointer(child: CustomPaint(painter: _Mask())),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crop Foto')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Text(
                'Geser dan cubit. Bagian di dalam lingkaran tampil sebagai '
                'avatar.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) =>
                      Center(child: _frame(box.biggest.shortestSide)),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Slider(
                      key: const Key('zoom-crop'),
                      min: 1,
                      max: kMaxZoom,
                      value: _crop.zoom,
                      onChanged: (zoom) => setState(() => _crop = zoomAt(
                          widget.source.width,
                          widget.source.height,
                          _crop,
                          zoom)),
                    ),
                  ),
                  Text('${_crop.zoom.toStringAsFixed(1)}x'),
                  TextButton(
                    onPressed: () => setState(() => _crop = kStartCrop),
                    child: const Text('Reset'),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('batal-crop'),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const Key('terapkan-crop'),
                      onPressed: () => Navigator.of(context).pop(_crop),
                      child: const Text('Terapkan Crop'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gelapkan luar lingkaran.
class _Mask extends CustomPainter {
  const _Mask();

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Offset.zero & size;
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(frame)
        ..addOval(frame),
      Paint()..color = AppColors.background.withValues(alpha: 0.72),
    );
    canvas.drawOval(
      frame.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = AppColors.accent.withValues(alpha: 0.8),
    );
  }

  @override
  bool shouldRepaint(_Mask oldDelegate) => false;
}
