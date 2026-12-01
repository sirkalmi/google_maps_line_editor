import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:google_maps_line_editor/google_maps_line_editor.dart';
import 'package:latlong2/latlong.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final png = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8]);
  final intermediatePng = Uint8List.fromList([9, 9, 9, 9, 9, 9, 9, 9]);

  gm.Marker markerById(Set<gm.Marker> markers, String id) {
    return markers.firstWhere((m) => m.markerId.value == id);
  }

  group('PolyEditor logic', () {
    test('add appends a point and triggers the callback', () {
      final points = <LatLng>[LatLng(1, 1)];
      LatLng? updated;
      final editor = PolyEditor(
        points: points,
        pointIcon: png,
        callbackRefresh: (p) => updated = p,
      );

      editor.add(points, LatLng(2, 2));

      expect(points, [LatLng(1, 1), LatLng(2, 2)]);
      expect(updated, LatLng(2, 2));
    });

    test('remove deletes the point at index and triggers the callback', () {
      final points = <LatLng>[LatLng(1, 1), LatLng(2, 2), LatLng(3, 3)];
      LatLng? updated;
      final editor = PolyEditor(
        points: points,
        pointIcon: png,
        callbackRefresh: (p) => updated = p,
      );

      final removed = editor.remove(1);

      expect(removed, LatLng(2, 2));
      expect(points, [LatLng(1, 1), LatLng(3, 3)]);
      expect(updated, LatLng(2, 2));
    });

    test('updateMarker updates the currently tracked point', () {
      final points = <LatLng>[LatLng(1, 1), LatLng(2, 2)];
      LatLng? updated;
      final editor = PolyEditor(
        points: points,
        pointIcon: png,
        callbackRefresh: (p) => updated = p,
      );

      final markers = editor.edit();
      markerById(markers, 'point_1').onDragStart!(gm.LatLng(2, 2));
      markerById(markers, 'point_1').onDrag!(gm.LatLng(5, 6));

      expect(points[1], LatLng(5, 6));
      expect(updated, LatLng(5, 6));
    });

    test('edit returns one draggable marker per vertex', () {
      final editor = PolyEditor(
        points: [LatLng(1, 1), LatLng(2, 2), LatLng(3, 3)],
        pointIcon: png,
      );

      final markers = editor.edit();

      expect(markers.length, 3);
      expect(markers.every((m) => m.draggable), isTrue);
      expect(markerById(markers, 'point_0').position, gm.LatLng(1, 1));
      expect(markerById(markers, 'point_2').position, gm.LatLng(3, 3));
    });

    test('edit returns intermediate markers between vertices', () {
      final editor = PolyEditor(
        points: [LatLng(0, 0), LatLng(10, 0)],
        pointIcon: png,
        intermediateIcon: intermediatePng,
      );

      final markers = editor.edit();

      expect(markers.length, 3);
      expect(markerById(markers, 'intermediate_0').position, gm.LatLng(5, 0));
    });

    test('intermediate drag start inserts a point that is then dragged', () {
      final editor = PolyEditor(
        points: [LatLng(0, 0), LatLng(10, 0)],
        pointIcon: png,
        intermediateIcon: intermediatePng,
      );

      final markers = editor.edit();
      final intermediate = markerById(markers, 'intermediate_0');
      intermediate.onDragStart!(gm.LatLng(5, 0));
      intermediate.onDrag!(gm.LatLng(7, 3));

      expect(editor.points, [LatLng(0, 0), LatLng(7, 3), LatLng(10, 0)]);
    });

    test('edit returns a close path marker for polygons', () {
      final editor = PolyEditor(
        points: [LatLng(0, 0), LatLng(10, 0), LatLng(10, 10)],
        pointIcon: png,
        intermediateIcon: intermediatePng,
        addClosePathMarker: true,
      );

      final markers = editor.edit();

      expect(
        markerById(markers, 'close_path').position,
        gm.LatLng(5, 5),
      );
    });

    test('close path marker drag start inserts a point at the end', () {
      final editor = PolyEditor(
        points: [LatLng(0, 0), LatLng(10, 0), LatLng(10, 10)],
        pointIcon: png,
        intermediateIcon: intermediatePng,
        addClosePathMarker: true,
      );

      final markers = editor.edit();
      final closePath = markerById(markers, 'close_path');
      closePath.onDragStart!(gm.LatLng(5, 5));
      closePath.onDrag!(gm.LatLng(3, 3));

      expect(editor.points, [LatLng(0, 0), LatLng(10, 0), LatLng(10, 10), LatLng(3, 3)]);
    });

    test('vertex markers delete on tap when deleteVertexOnTap is true', () {
      final points = <LatLng>[LatLng(1, 1), LatLng(2, 2)];
      final editor = PolyEditor(
        points: points,
        pointIcon: png,
        deleteVertexOnTap: true,
      );

      markerById(editor.edit(), 'point_1').onTap!();

      expect(points, [LatLng(1, 1)]);
    });

    test('vertex markers do not delete on tap when deleteVertexOnTap is false', () {
      final points = <LatLng>[LatLng(1, 1), LatLng(2, 2)];
      final editor = PolyEditor(
        points: points,
        pointIcon: png,
        deleteVertexOnTap: false,
      );

      expect(markerById(editor.edit(), 'point_1').onTap, isNull);
    });
  });
}
