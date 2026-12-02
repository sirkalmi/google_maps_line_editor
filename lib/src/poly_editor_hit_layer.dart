import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;

import 'poly_editor.dart';

/// Transparent gesture targets placed over the map markers so the polygon
/// editor reacts to drags immediately.
///
/// The Android Google Maps SDK only starts dragging a marker after a long
/// press. This overlay intercepts the touch right away (with a uniform hit
/// area for both vertex and intermediate markers), converts the finger
/// position to map coordinates and moves the underlying point directly through
/// [PolyEditor]. On other platforms it renders nothing and the native marker
/// drag keeps working.
///
/// Place it in a [Stack] directly above the [gm.GoogleMap] (same size and
/// position), pass the map controller created in `onMapCreated` and call
/// [PolyEditorHitLayerState.onCameraMoved] from the map's `onCameraMove`
/// callback so the hit targets keep track of the markers.
class PolyEditorHitLayer extends StatefulWidget {
  const PolyEditorHitLayer({
    super.key,
    required this.controller,
    required this.editor,
    this.hitSize = 44,
    this.enabled,
  });

  /// The map controller, used to convert between screen and map coordinates.
  final gm.GoogleMapController controller;

  /// The editor this layer drives.
  final PolyEditor editor;

  /// Edge length (logical pixels) of the transparent square hit target around
  /// every marker. The same size is used for vertex and intermediate markers.
  final double hitSize;

  /// When false the layer renders nothing (e.g. on platforms where the native
  /// marker drag already starts without a long press). Defaults to
  /// [defaultEnabled].
  final bool? enabled;

  static bool get defaultEnabled =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get _enabled => enabled ?? defaultEnabled;

  @override
  State<PolyEditorHitLayer> createState() => PolyEditorHitLayerState();
}

class PolyEditorHitLayerState extends State<PolyEditorHitLayer> {
  final Map<String, gm.Marker> _markers = {};
  final Map<String, Offset> _positions = {};
  bool _refreshing = false;
  int? _dragIndex;
  int _updateSeq = 0;

  double get _dpr => MediaQuery.of(context).devicePixelRatio;

  @override
  void initState() {
    super.initState();
    _refreshPositions();
  }

  @override
  void didUpdateWidget(covariant PolyEditorHitLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    _refreshPositions();
  }

  /// Recomputes the screen positions of all markers. Call this from the map's
  /// `onCameraMove` callback.
  void onCameraMoved() => _refreshPositions();

  Future<void> _refreshPositions() async {
    if (!widget._enabled || _dragIndex != null || _refreshing) {
      return;
    }
    _refreshing = true;
    try {
      final markers = widget.editor.edit();
      final markerById = <String, gm.Marker>{};
      final positions = <String, Offset>{};
      for (final marker in markers) {
        markerById[marker.markerId.value] = marker;
        try {
          final screen =
              await widget.controller.getScreenCoordinate(marker.position);
          positions[marker.markerId.value] =
              Offset(screen.x / _dpr, screen.y / _dpr);
        } catch (_) {
          // The map might not be fully initialized yet; a later refresh fixes it.
        }
      }
      if (mounted) {
        setState(() {
          _markers
            ..clear()
            ..addAll(markerById);
          _positions
            ..clear()
            ..addAll(positions);
        });
      }
    } finally {
      _refreshing = false;
    }
  }

  void _onTap(String id) {
    if (!widget.editor.deleteVertexOnTap) return;
    if (!id.startsWith('point_')) return;
    final index = int.parse(id.substring('point_'.length));
    widget.editor.remove(index);
    _refreshPositions();
  }

  void _onPanStart(DragStartDetails details, String id) {
    final marker = _markers[id];
    if (marker == null) {
      return;
    }
    final points = widget.editor.points;
    if (id.startsWith('point_')) {
      _dragIndex = int.parse(id.substring('point_'.length));
    } else {
      // Grabbing an intermediate (or the close path) marker converts it into a
      // real vertex, exactly like the native drag path in PolyEditor.edit().
      final insertAt = id.startsWith('intermediate_')
          ? int.parse(id.substring('intermediate_'.length)) + 1
          : points.length;
      points.insert(insertAt, PolyEditor.toLatLng(marker.position));
      _dragIndex = insertAt;
      widget.editor.callbackRefresh?.call(null);
    }
  }

  Future<void> _onPanUpdate(DragUpdateDetails details, String id) async {
    final index = _dragIndex;
    final boxPosition = _positions[id];
    if (index == null || boxPosition == null) {
      return;
    }
    final logical = boxPosition + details.localPosition;
    final seq = ++_updateSeq;
    try {
      final ll = await widget.controller.getLatLng(
        gm.ScreenCoordinate(
          x: (logical.dx * _dpr).round(),
          y: (logical.dy * _dpr).round(),
        ),
      );
      if (seq != _updateSeq || _dragIndex == null) {
        return;
      }
      widget.editor.points[index] = PolyEditor.toLatLng(ll);
      widget.editor.callbackRefresh?.call(PolyEditor.toLatLng(ll));
    } catch (_) {
      // The map might be mid-layout; the next update retries.
    }
  }

  void _onPanEnd(DragEndDetails details) {
    _dragIndex = null;
    _refreshPositions();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget._enabled || _positions.isEmpty) {
      return const SizedBox.shrink();
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (final entry in _positions.entries)
          Positioned(
            left: entry.value.dx - widget.hitSize / 2,
            top: entry.value.dy - widget.hitSize / 2,
            width: widget.hitSize,
            height: widget.hitSize,
            child: GestureDetector(
              key: ValueKey(entry.key),
              behavior: HitTestBehavior.opaque,
              onTap: () => _onTap(entry.key),
              onPanStart: (details) => _onPanStart(details, entry.key),
              onPanUpdate: (details) => _onPanUpdate(details, entry.key),
              onPanEnd: _onPanEnd,
            ),
          ),
      ],
    );
  }
}
