import 'package:flutter/material.dart';
import '../app_contracts.dart';
import 'camera_rig.dart';
import 'scene_meshes.dart';

class PureCodeSceneCanvas extends StatelessWidget {
  final LevelSnapshot snapshot;
  final PureCodeCamera camera;
  final bool faceToFaceMode;

  const PureCodeSceneCanvas({
    super.key,
    required this.snapshot,
    required this.camera,
    this.faceToFaceMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final meshes = faceToFaceMode
        ? SceneMeshBuilder.buildFaceToFaceStageMeshes(snapshot.preMissionLine)
        : SceneMeshBuilder.buildWorldMeshes(snapshot);

    return CustomPaint(
      painter: _Procedural3DPainter(
        meshes: meshes,
        camera: camera,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _Procedural3DPainter extends CustomPainter {
  final List<ProceduralMesh> meshes;
  final PureCodeCamera camera;

  _Procedural3DPainter({
    required this.meshes,
    required this.camera,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0D1321), Color(0xFF1D2D44)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final projectedEntries = <({ProceduralMesh mesh, ProjectedPoint pt})>[];
    for (final mesh in meshes) {
      final pt = camera.project(mesh.position, size);
      if (pt.visible) {
        projectedEntries.add((mesh: mesh, pt: pt));
      }
    }

    // Painter's depth sort (farthest first)
    projectedEntries.sort((a, b) => b.pt.depth.compareTo(a.pt.depth));

    for (final entry in projectedEntries) {
      final mesh = entry.mesh;
      final pt = entry.pt;
      final radius = ((mesh.scale.x + mesh.scale.z) * 0.5 * (camera.fovScale / pt.depth))
          .clamp(5.0, 96.0);

      final paint = Paint()..color = mesh.color;
      if (mesh.kind == 'floor_slab') {
        final rect = Rect.fromCenter(
          center: Offset(pt.sx, pt.sy),
          width: (mesh.scale.x * (camera.fovScale / pt.depth)).clamp(40.0, size.width * 0.92),
          height: (mesh.scale.z * (camera.fovScale / pt.depth)).clamp(30.0, size.height * 0.78),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(14)),
          paint,
        );
      } else if (mesh.kind == 'diploma_certificate') {
        final rect = Rect.fromCenter(
          center: Offset(pt.sx, pt.sy),
          width: radius * 2.2,
          height: radius * 0.72,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(6)),
          paint,
        );
        final border = Paint()
          ..color = const Color(0xFF1D2D44)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(6)),
          border,
        );
      } else {
        canvas.drawCircle(Offset(pt.sx, pt.sy), radius * 0.55, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Procedural3DPainter oldDelegate) {
    return oldDelegate.meshes != meshes || oldDelegate.camera != camera;
  }
}
