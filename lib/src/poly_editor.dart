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

    for (var c = 0; c < points.length; c++) {
      final indexClosure = c;
      dragMarkers.add(
        gm.Marker(
          markerId: gm.MarkerId('point_$c'),
          position: _toGoogle(points[c]),
          draggable: true,
          consumeTapEvents: true,
          icon: _descriptor(pointIcon),
          onTap: deleteVertexOnTap ? () => remove(indexClosure) : null,
          onDragStart: (_) => _markerToUpdate = indexClosure,
          onDrag: (point) => updateMarker(_toLatLng(point)),
          onDragEnd: (point) => updateMarker(_toLatLng(point)),
        ),
      );
    }

    for (var c = 0; c < points.length - 1; c++) {
      final polyPoint = points[c];
      final polyPoint2 = points[c + 1];

      if (intermediateIcon != null) {
        final indexClosure = c;
        final intermediatePoint = LatLng(
          polyPoint.latitude + (polyPoint2.latitude - polyPoint.latitude) / 2,
          polyPoint.longitude +
              (polyPoint2.longitude - polyPoint.longitude) / 2,
        );

        dragMarkers.add(
          gm.Marker(
            markerId: gm.MarkerId('intermediate_$c'),
            position: _toGoogle(intermediatePoint),
            draggable: true,
            consumeTapEvents: true,
            icon: _descriptor(intermediateIcon!),
            onDragStart: (_) {
              points.insert(indexClosure + 1, intermediatePoint);
              _markerToUpdate = indexClosure + 1;
            },
            onDrag: (point) => updateMarker(_toLatLng(point)),
            onDragEnd: (point) => updateMarker(_toLatLng(point)),
          ),
        );
      }
    }

    if (addClosePathMarker && (points.length > 2)) {
      if (intermediateIcon != null) {
        final finalPointIndex = points.length - 1;
        final intermediatePoint = LatLng(
          points[finalPointIndex].latitude +
              (points[0].latitude - points[finalPointIndex].latitude) / 2,
          points[finalPointIndex].longitude +
              (points[0].longitude - points[finalPointIndex].longitude) / 2,
        );
        final indexClosure = points.length - 1;

        dragMarkers.add(
          gm.Marker(
            markerId: gm.MarkerId('close_path'),
            position: _toGoogle(intermediatePoint),
            draggable: true,
            consumeTapEvents: true,
            icon: _descriptor(intermediateIcon!),
            onDragStart: (_) {
              points.insert(indexClosure + 1, intermediatePoint);
              _markerToUpdate = indexClosure + 1;
            },
            onDrag: (point) => updateMarker(_toLatLng(point)),
            onDragEnd: (point) => updateMarker(_toLatLng(point)),
          ),
        );
      }
    }

    return dragMarkers;
  }

  gm.BitmapDescriptor _descriptor(Uint8List png) =>
      gm.BitmapDescriptor.bytes(png, imagePixelRatio: _devicePixelRatio);

  static LatLng _toLatLng(gm.LatLng point) =>
      LatLng(point.latitude, point.longitude);

  static gm.LatLng _toGoogle(LatLng point) =>
      gm.LatLng(point.latitude, point.longitude);
}
