import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

class EditorIcon {
  static const double pointSize = 30;
  static const double intermediateSize = 24;

  /// Renders the PNG bytes of a square vertex marker icon at the device pixel
  /// ratio, ready for [PolyEditor.pointIcon].
  static Future<Uint8List> pointIcon({Color color = Colors.grey}) => _draw(
        size: pointSize,
        painter: (canvas, size) {
          final paint = Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5;
          final rect = Rect.fromLTWH(5, 5, size - 10, size - 10);
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(1.5)),
            paint,
          );
        },
      );

  /// Renders the PNG bytes of a round intermediate marker icon at the device
  /// pixel ratio, ready for [PolyEditor.intermediateIcon].
  static Future<Uint8List> intermediateIcon({Color color = Colors.grey}) =>
      _draw(
        size: intermediateSize,
        painter: (canvas, size) {
          final paint = Paint()..color = color;
          canvas.drawCircle(
            Offset(size / 2, size / 2),
            size / 2 - 2,
            paint,
          );
        },
      );

  static Future<Uint8List> _draw({
    required double size,
    required void Function(Canvas canvas, double size) painter,
  }) async {
    final dpr =
        WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(dpr);
    painter(canvas, size);
    final image = await recorder.endRecording().toImage(
          (size * dpr).round(),
          (size * dpr).round(),
        );
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }
}
