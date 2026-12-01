## [0.1.0] - 2026-12-01

- Initial Google Maps port of `flutter_map_line_editor`
- Native draggable markers via `google_maps_flutter`
- Tap a vertex marker to delete it (no long-press on Google Maps markers)
- Intermediate point insertion and close path marker support
- Icons provided as PNG bytes, sized correctly on every DPI
- Markers anchored at their center so vertices align with the drawn polygon
- Marker and bitmap descriptor identity is cached across rebuilds to avoid marker flicker while dragging
- While dragging an intermediate marker it takes the vertex icon and position, so no duplicate circle stays next to the new vertex
