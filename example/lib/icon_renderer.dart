import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

class IconRenderer {
  static Future<Uint8List?> render(
    BuildContext context,
    Widget icon, {
    Size size = const Size(30, 30),
  }) async {
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) {
      return null;
    }
    final dpr = View.of(context).devicePixelRatio;
    final key = GlobalKey();
    final entry = OverlayEntry(
      builder: (_) => IgnorePointer(
        child: Transform.translate(
          offset: const Offset(-100000, -100000),
          child: RepaintBoundary(
            key: key,
            child: SizedBox(
              width: size.width,
              height: size.height,
              child: icon,
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: dpr);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } finally {
      entry.remove();
    }
  }
}
