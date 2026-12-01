import 'package:example/icon_renderer.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:google_maps_line_editor/google_maps_line_editor.dart';
import 'package:latlong2/latlong.dart';

class PolygonPage extends StatefulWidget {
  const PolygonPage({super.key});

  @override
  State<PolygonPage> createState() => _PolygonPageState();
}

class _PolygonPageState extends State<PolygonPage> {
  PolyEditor? polyEditor;

  final polyPoints = <LatLng>[];

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) => _initEditor());
  }

  Future<void> _initEditor() async {
    final pointIcon = await IconRenderer.render(
      context,
      const Icon(Icons.crop_square, size: 23, color: Colors.black87),
      size: const Size(30, 30),
    );
    if (!mounted) {
      return;
    }
    final intermediateIcon = await IconRenderer.render(
      context,
      const Icon(Icons.lens, size: 15, color: Colors.grey),
      size: const Size(30, 30),
    );
    if (!mounted || pointIcon == null || intermediateIcon == null) {
      return;
    }
    setState(() {
      polyEditor = PolyEditor(
        addClosePathMarker: true,
        points: polyPoints,
        pointIcon: pointIcon,
        intermediateIcon: intermediateIcon,
        callbackRefresh: (_) => setState(() {}),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final polygonPoints = polyPoints
        .map((p) => gm.LatLng(p.latitude, p.longitude))
        .toList();
    final polygons = polygonPoints.length >= 3
        ? {
            gm.Polygon(
              polygonId: const gm.PolygonId('editor'),
              points: polygonPoints,
              fillColor: Colors.deepOrange.withValues(alpha: 0.2),
              strokeColor: Colors.red,
              strokeWidth: 4,
            ),
          }
        : <gm.Polygon>{};

    return Scaffold(
      appBar: AppBar(title: const Text('Polygon example')),
      body: gm.GoogleMap(
        initialCameraPosition: const gm.CameraPosition(
          target: gm.LatLng(45.5231, -122.6765),
          zoom: 10,
        ),
        onTap: (ll) {
          polyEditor?.add(polyPoints, LatLng(ll.latitude, ll.longitude));
        },
        polygons: polygons,
        markers: polyEditor?.edit() ?? {},
      ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.replay),
        onPressed: () {
          setState(() {
            polyPoints.clear();
          });
        },
      ),
    );
  }
}
