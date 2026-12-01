import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:google_maps_line_editor/google_maps_line_editor.dart';
import 'package:latlong2/latlong.dart';

class PolylinePage extends StatefulWidget {
  const PolylinePage({super.key});

  @override
  State<PolylinePage> createState() => _PolylinePageState();
}

class _PolylinePageState extends State<PolylinePage> {
  PolyEditor? polyEditor;

  final polyPoints = <LatLng>[];

  @override
  void initState() {
    super.initState();

    _initEditor();
  }

  Future<void> _initEditor() async {
    final pointIcon = await EditorIcon.pointIcon();
    final intermediateIcon = await EditorIcon.intermediateIcon();
    if (!mounted) {
      return;
    }
    setState(() {
      polyEditor = PolyEditor(
        addClosePathMarker: false,
        points: polyPoints,
        pointIcon: pointIcon,
        intermediateIcon: intermediateIcon,
        callbackRefresh: (_) => setState(() {}),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final polylines = {
      gm.Polyline(
        polylineId: const gm.PolylineId('editor'),
        color: Colors.deepOrange,
        width: 4,
        points: polyPoints
            .map((p) => gm.LatLng(p.latitude, p.longitude))
            .toList(),
      ),
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Polyline example')),
      body: gm.GoogleMap(
        initialCameraPosition: const gm.CameraPosition(
          target: gm.LatLng(45.5231, -122.6765),
          zoom: 10,
        ),
        onTap: (ll) {
          polyEditor?.add(polyPoints, LatLng(ll.latitude, ll.longitude));
        },
        polylines: polylines,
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
