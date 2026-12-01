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

    test(
        'the dragged intermediate takes the vertex position and the duplicate vertex marker is skipped',
        () {
      final editor = PolyEditor(
        points: [LatLng(0, 0), LatLng(10, 0)],
        pointIcon: png,
        intermediateIcon: intermediatePng,
      );

      final markers = editor.edit();
      final intermediate = markerById(markers, 'intermediate_0');
      intermediate.onDragStart!(gm.LatLng(5, 0));
      intermediate.onDrag!(gm.LatLng(7, 3));
      final during = editor.edit();

      final dragged = markerById(during, 'intermediate_0');
      expect(dragged.position, gm.LatLng(7, 3));
      expect(during.any((m) => m.markerId.value == 'point_1'), isFalse);
      expect(during.length, 4);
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

      expect(editor.points,
          [LatLng(0, 0), LatLng(10, 0), LatLng(10, 10), LatLng(3, 3)]);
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

    test('vertex markers do not delete on tap when deleteVertexOnTap is false',
        () {
      final points = <LatLng>[LatLng(1, 1), LatLng(2, 2)];
      final editor = PolyEditor(
        points: points,
        pointIcon: png,
        deleteVertexOnTap: false,
      );

      expect(markerById(editor.edit(), 'point_1').onTap, isNull);
    });

    test('unchanged markers keep their identity across edit calls', () {
      final editor = PolyEditor(
        points: [LatLng(1, 1), LatLng(2, 2), LatLng(3, 3)],
        pointIcon: png,
      );

      final first = editor.edit();
      final second = editor.edit();

      expect(
          identical(
              markerById(first, 'point_0'), markerById(second, 'point_0')),
          isTrue);
      expect(
          identical(
              markerById(first, 'point_2'), markerById(second, 'point_2')),
          isTrue);
    });

    test(
        'markers keep identity during a drag and the dragged one is rebuilt on drag end',
        () {
      final editor = PolyEditor(
        points: [LatLng(1, 1), LatLng(2, 2), LatLng(3, 3)],
        pointIcon: png,
      );

      final before = editor.edit();
      final point0 = markerById(before, 'point_0');
      final point1 = markerById(before, 'point_1');
      point1.onDragStart!(gm.LatLng(2, 2));
      point1.onDrag!(gm.LatLng(4, 4));
      final during = editor.edit();
      expect(identical(markerById(during, 'point_0'), point0), isTrue);
      expect(identical(markerById(during, 'point_1'), point1), isTrue);
      expect(editor.points[1], LatLng(4, 4));

      point1.onDragEnd!(gm.LatLng(4, 4));
      final after = editor.edit();
      expect(identical(markerById(after, 'point_1'), point1), isFalse);
      expect(markerById(after, 'point_1').position, gm.LatLng(4, 4));
    });
  });
}
