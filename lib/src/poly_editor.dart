import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:latlong2/latlong.dart';

class PolyEditor {
  final List<LatLng> points;
  final Uint8List pointIcon;
  final Size pointIconSize;
  final Uint8List? intermediateIcon;
  final Size intermediateIconSize;
  final void Function(LatLng? updatePoint)? callbackRefresh;
  final bool addClosePathMarker;
  final bool deleteVertexOnTap;

  PolyEditor({
    required this.points,
    required this.pointIcon,
    this.intermediateIcon,
    this.callbackRefresh,
    this.addClosePathMarker = false,
    this.deleteVertexOnTap = true,
    this.pointIconSize = const Size(30, 30),
    this.intermediateIconSize = const Size(30, 30),
  });

  int? _markerToUpdate;
  String? _draggingMarkerId;

  final Map<String, gm.Marker> _markerCache = {};
  gm.BitmapDescriptor? _pointDescriptor;
  gm.BitmapDescriptor? _intermediateDescriptor;

  double get _devicePixelRatio =>
      WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;

  void updateMarker(LatLng point) {
    if (_markerToUpdate != null) {
      points[_markerToUpdate!] = point;
    }
    callbackRefresh?.call(point);
  }

  List add(List<LatLng> pointsList, LatLng point) {
    pointsList.add(point);
    callbackRefresh?.call(point);
    return pointsList;
  }

  LatLng remove(int index) {
    final point = points.removeAt(index);
    callbackRefresh?.call(point);
    return point;
  }

  Set<gm.Marker> edit() {
    final dragMarkers = <gm.Marker>{};
    final expectedIds = <String>{};
    final convertingDrag = _draggingMarkerId != null &&
        (_draggingMarkerId!.startsWith('intermediate_') ||
            _draggingMarkerId == 'close_path');
    final convertingIndex = _markerToUpdate;

    for (var c = 0; c < points.length; c++) {
      if (convertingDrag && c == convertingIndex) {
        continue;
      }
      final indexClosure = c;
      final id = 'point_$c';
      expectedIds.add(id);
      dragMarkers.add(
        _marker(
          id: id,
          position: _toGoogle(points[c]),
          icon: pointIcon,
          keepCached: _draggingMarkerId == id,
          onTap: deleteVertexOnTap ? () => remove(indexClosure) : null,
          onDragStart: (_) {
            _markerToUpdate = indexClosure;
            _draggingMarkerId = id;
          },
          onDrag: (point) => updateMarker(_toLatLng(point)),
          onDragEnd: (point) {
            updateMarker(_toLatLng(point));
            _markerToUpdate = null;
            _draggingMarkerId = null;
          },
        ),
      );
    }

    for (var c = 0; c < points.length - 1; c++) {
      final polyPoint = points[c];
      final polyPoint2 = points[c + 1];

      if (intermediateIcon != null) {
        final indexClosure = c;
        final id = 'intermediate_$c';
        expectedIds.add(id);
        final isDragged = _draggingMarkerId == id;
        final intermediatePoint = isDragged && convertingIndex != null
            ? points[convertingIndex]
            : LatLng(
                polyPoint.latitude +
                    (polyPoint2.latitude - polyPoint.latitude) / 2,
                polyPoint.longitude +
                    (polyPoint2.longitude - polyPoint.longitude) / 2,
              );

        dragMarkers.add(
          _marker(
            id: id,
            position: _toGoogle(intermediatePoint),
            icon: isDragged ? pointIcon : intermediateIcon!,
            keepCached: false,
            onTap: null,
            onDragStart: (_) {
              points.insert(indexClosure + 1, intermediatePoint);
              _markerToUpdate = indexClosure + 1;
              _draggingMarkerId = id;
            },
            onDrag: (point) => updateMarker(_toLatLng(point)),
            onDragEnd: (point) {
              updateMarker(_toLatLng(point));
              _markerToUpdate = null;
              _draggingMarkerId = null;
            },
          ),
        );
      }
    }

    if (addClosePathMarker && (points.length > 2)) {
      if (intermediateIcon != null) {
        final finalPointIndex = points.length - 1;
        const id = 'close_path';
        expectedIds.add(id);
        final isDragged = _draggingMarkerId == id;
        final intermediatePoint = isDragged && convertingIndex != null
            ? points[convertingIndex]
            : LatLng(
                points[finalPointIndex].latitude +
                    (points[0].latitude -
                        points[finalPointIndex].latitude) /
                        2,
                points[finalPointIndex].longitude +
                    (points[0].longitude -
                        points[finalPointIndex].longitude) /
                        2,
              );
        final indexClosure = points.length - 1;

        dragMarkers.add(
          _marker(
            id: id,
            position: _toGoogle(intermediatePoint),
            icon: isDragged ? pointIcon : intermediateIcon!,
            keepCached: false,
            onTap: null,
            onDragStart: (_) {
              points.insert(indexClosure + 1, intermediatePoint);
              _markerToUpdate = indexClosure + 1;
              _draggingMarkerId = id;
            },
            onDrag: (point) => updateMarker(_toLatLng(point)),
            onDragEnd: (point) {
              updateMarker(_toLatLng(point));
              _markerToUpdate = null;
              _draggingMarkerId = null;
            },
          ),
        );
      }
    }

    _markerCache.removeWhere((id, _) => !expectedIds.contains(id));
    return dragMarkers;
  }

  gm.Marker _marker({
    required String id,
    required gm.LatLng position,
    required Uint8List icon,
    required bool keepCached,
    required VoidCallback? onTap,
    required void Function(gm.LatLng) onDragStart,
    required void Function(gm.LatLng) onDrag,
    required void Function(gm.LatLng) onDragEnd,
  }) {
    final cached = _markerCache[id];
    if (cached != null && (keepCached || cached.position == position)) {
      return cached;
    }
    final marker = gm.Marker(
      markerId: gm.MarkerId(id),
      position: position,
      anchor: const Offset(0.5, 0.5),
      draggable: true,
      consumeTapEvents: true,
      icon: _descriptor(icon),
      onTap: onTap,
      onDragStart: onDragStart,
      onDrag: onDrag,
      onDragEnd: onDragEnd,
    );
    _markerCache[id] = marker;
    return marker;
  }

  gm.BitmapDescriptor _descriptor(Uint8List png) {
    if (identical(png, pointIcon)) {
      return _pointDescriptor ??=
          gm.BitmapDescriptor.bytes(png, imagePixelRatio: _devicePixelRatio);
    }
    return _intermediateDescriptor ??=
        gm.BitmapDescriptor.bytes(png, imagePixelRatio: _devicePixelRatio);
  }

  static LatLng _toLatLng(gm.LatLng point) =>
      LatLng(point.latitude, point.longitude);

  static gm.LatLng _toGoogle(LatLng point) =>
      gm.LatLng(point.latitude, point.longitude);
}
