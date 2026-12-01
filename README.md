# Google Maps Line & Polygon Editor

[![License: MIT][license_badge]][license_link]

A basic line and polygon editor for
[`google_maps_flutter`](https://pub.dev/packages/google_maps_flutter), using
the native draggable markers of the Google Maps SDK.

This project is a Google Maps port of
[`flutter_map_line_editor`](https://github.com/ibrierley/flutter_map_line_editor)
(which targets `flutter_map`/OSM). The editor logic (vertex add/remove/move,
intermediate point insertion, close path marker) is kept aligned with the
original so that future upstream fixes can be merged.

## Getting started

To use this package, first add `google_maps_line_editor` as a
[dependency in your `pubspec.yaml` file][using-packages-link]:

```yaml
dependencies:
  google_maps_line_editor: <latest version>
```

Also make sure `google_maps_flutter` is configured with a valid Google Maps
API key for your platform.

## Usage

The `PolyEditor` takes a list of `LatLng` points (from `latlong2`) that will be
edited in place, and the PNG bytes of the icon to use for each vertex:

```dart
import 'package:google_maps_line_editor/google_maps_line_editor.dart';
import 'package:latlong2/latlong.dart';

var polyEditor = PolyEditor(
  points: testPolyline.points,
  pointIcon: vertexIconPng,           // Uint8List, rendered at devicePixelRatio
  intermediateIcon: intermediatePng,  // optional, drag to split the line
  callbackRefresh: () => { this.setState(() {}) },
  addClosePathMarker: false,          // set to true for polygons
);
```

- **Icons are PNG bytes, not widgets.** Render your icon widget to PNG with
  `RepaintBoundary.toImage(pixelRatio: devicePixelRatio)` (or produce the bytes
  any other way). The editor applies the device pixel ratio itself via
  `BitmapDescriptor.bytes(..., imagePixelRatio: devicePixelRatio)` so the
  markers keep their logical size on every DPI.
- Tap the map to add a point, drag the main points to move them, drag the
  intermediate points to create a new point there, **tap a vertex to delete
  it** (Google Maps markers have no long-press callback; disable with
  `deleteVertexOnTap: false` and provide your own delete UI).

Add the returned markers to your `GoogleMap`:

```dart
GoogleMap(
  initialCameraPosition: const CameraPosition(
    target: LatLng(45.5231, -122.6765),
    zoom: 10,
  ),
  onTap: (ll) {
    polyEditor.add(testPolyline.points, LatLng(ll.latitude, ll.longitude));
  },
  markers: polyEditor.edit(),
  polylines: {
    Polyline(
      polylineId: const PolylineId('editor'),
      points: testPolyline.points.map((p) => LatLng(p.latitude, p.longitude)).toList(),
    ),
  },
)
```

## Differences to `flutter_map_line_editor`

- Coordinate type is kept as `latlong2`'s `LatLng`; conversion to the Google
  Maps `LatLng` happens at the marker boundary.
- Icons are `Uint8List` (PNG) instead of `Widget`.
- Vertices are deleted by **tap** instead of long-press.
- The polygon/polyline itself is drawn by the consumer (native `Polygon` /
  `Polyline`), as the Google Maps SDK has no vertex-editing built in.

See the `example` directory for a complete example app.

## License

This package is licensed under the permissive [MIT License][mit-license-link].
See the [`LICENSE`][license-link] file in this repository to get a full copy.
The editor logic is derived from `flutter_map_line_editor`
(Copyright Ian Brierley, MIT).

[license_badge]: https://img.shields.io/badge/license-MIT-blue.svg
[license_link]: https://raw.githubusercontent.com/sirkalmi/google_maps_line_editor/master/LICENSE
[mit-license-link]: https://mit-license.org/
[using-packages-link]: https://docs.flutter.dev/packages-and-plugins/using-packages
