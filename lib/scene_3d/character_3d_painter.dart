import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../app_contracts.dart';
import '../campaign/chapter_catalog.dart';
import 'character_3d_painter.dart';
import 'scene_meshes.dart';

class PureCodeSceneCanvas extends StatelessWidget {
  final LevelSnapshot snapshot;
  final PureCodeCamera camera;
  final bool faceToFaceMode;
  final double grabPulse;
  final double talkPulse;

  const PureCodeSceneCanvas({
    super.key,
    required this.snapshot,
    required this.camera,
    this.faceToFaceMode = false,
    this.grabPulse = 0.0,
    this.talkPulse = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final safe = snapshot.sanitize();
    final blueprint = ChapterCatalog.blueprintFor(safe.chapter);
    final meshes = faceToFaceMode
        ? SceneMeshBuilder.buildFaceToFaceStageMeshes(safe.preMissionLine)
        : SceneMeshBuilder.buildWorldMeshes(safe);

    return CustomPaint(
      painter: _RobberyBob3DScenePainter(
        snapshot: safe,
        blueprint: blueprint,
        meshes: meshes,
        camera: camera,
        faceToFaceMode: faceToFaceMode,
        grabPulse: grabPulse,
        talkPulse: talkPulse,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _RobberyBob3DScenePainter extends CustomPainter {
  final LevelSnapshot snapshot;
  final ChapterBlueprint blueprint;
  final List<ProceduralMesh> meshes;
  final PureCodeCamera camera;
  final bool faceToFaceMode;
  final double grabPulse;
  final double talkPulse;

  _RobberyBob3DScenePainter({
    required this.snapshot,
    required this.blueprint,
    required this.meshes,
    required this.camera,
    required this.faceToFaceMode,
    required this.grabPulse,
    required this.talkPulse,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    if (faceToFaceMode) {
      _paintFaceToFaceInteriorStage(canvas, size);
      return;
    }

    _paintLayeredHeistRoom(canvas, size);

    final projectedEntries = <({ProceduralMesh mesh, ProjectedPoint pt})>[];
    for (final mesh in meshes) {
      final pt = camera.project(mesh.position, size);
      if (pt.visible) {
        projectedEntries.add((mesh: mesh, pt: pt));
      }
    }

    projectedEntries.sort((a, b) => b.pt.depth.compareTo(a.pt.depth));

    final animClock = (snapshot.baggedCount * 0.75) + (snapshot.level * 0.35);

    for (final entry in projectedEntries) {
      final mesh = entry.mesh;
      final pt = entry.pt;
      final depthScale =
          (camera.fovScale / math.max(pt.depth, 1.2)).clamp(0.65, 1.95);

      if (mesh.kind == 'floor_slab') {
        _draw3DFloorSlab(canvas, size, Offset(pt.sx, pt.sy), depthScale);
      } else if (mesh.kind == 'diploma_certificate') {
        _draw3DDiplomaCard(canvas, Offset(pt.sx, pt.sy), depthScale);
      } else if (mesh.kind.contains('extract')) {
        _draw3DExitPad(canvas, Offset(pt.sx, pt.sy), depthScale);
      } else if (mesh.kind.contains('loot')) {
        _draw3DLootItem(canvas, Offset(pt.sx, pt.sy), depthScale, mesh.color);
      } else {
        final role = Character3DRenderer.resolveRole(mesh.kind);
        final isGuard = role == CharacterVisualRole.securityGuard ||
            role == CharacterVisualRole.fastAgent;
        final isBob = role == CharacterVisualRole.bob;

        if (isGuard) {
          canvas.drawCircle(
            Offset(pt.sx, pt.sy + 6 * depthScale),
            46 * depthScale,
            Paint()
              ..shader = RadialGradient(
                colors: [
                  const Color(0xFFFACC15).withValues(alpha: 0.28),
                  const Color(0xFFFACC15).withValues(alpha: 0.0),
                ],
              ).createShader(
                Rect.fromCircle(
                  center: Offset(pt.sx, pt.sy + 6 * depthScale),
                  radius: 46 * depthScale,
                ),
              ),
          );
        }

        Character3DRenderer.paintCharacter3D(
          canvas: canvas,
          baseCenter: Offset(pt.sx, pt.sy),
          scale: depthScale.clamp(0.72, 1.55),
          role: role,
          facingRight: true,
          walkPhase: isBob ? animClock * 2.2 : animClock * 1.4,
          grabAmount: isBob ? grabPulse : 0.0,
          talkAmount: isBob ? talkPulse : 0.0,
          showNameTag: isBob,
          nameTagText: isBob ? 'Bob' : '',
        );
      }
    }
  }

  void _paintLayeredHeistRoom(Canvas canvas, Size size) {
    final wallH = size.height * 0.31;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, wallH),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            blueprint.wallTone.withValues(alpha: 0.72),
            blueprint.wallTone,
            const Color(0xFF0F172A),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, wallH)),
    );

    for (final frac in [0.18, 0.50, 0.82]) {
      final winRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(size.width * frac, wallH * 0.48),
          width: size.width * 0.15,
          height: wallH * 0.46,
        ),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        winRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              blueprint.accentColor.withValues(alpha: 0.65),
              const Color(0xFF0F172A),
            ],
          ).createShader(winRect.outerRect),
      );
      canvas.drawRRect(
        winRect,
        Paint()
          ..color = const Color(0xFFCBD5E1).withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
    }

    canvas.drawRect(
      Rect.fromLTWH(0, wallH - 8, size.width, 8),
      Paint()..color = blueprint.accentColor.withValues(alpha: 0.55),
    );

    final floorRect =
        Rect.fromLTWH(0, wallH, size.width, size.height - wallH);
    canvas.drawRect(
      floorRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            blueprint.floorPrimary,
            blueprint.floorSecondary,
            const Color(0xFF111827),
          ],
        ).createShader(floorRect),
    );

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.11)
      ..strokeWidth = 1.0;

    for (int i = -7; i <= 7; i++) {
      final topX = size.width * 0.5 + i * (size.width * 0.055);
      final botX = size.width * 0.5 + i * (size.width * 0.15);
      canvas.drawLine(
        Offset(topX, wallH),
        Offset(botX, size.height),
        gridPaint,
      );
    }
    for (int row = 1; row <= 7; row++) {
      final t = row / 7.0;
      final y = wallH + (size.height - wallH) * math.pow(t, 1.3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  void _paintFaceToFaceInteriorStage(Canvas canvas, Size size) {
    _paintLayeredHeistRoom(canvas, size);

    final stageY = size.height * 0.45;
    final leftX = size.width * 0.23;
    final rightX = size.width * 0.77;

    final rugRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, stageY + 12),
        width: size.width * 0.86,
        height: 44,
      ),
      const Radius.circular(22),
    );
    canvas.drawRRect(
      rugRect,
      Paint()
        ..shader = LinearGradient(
          colors: [
            blueprint.floorSecondary,
            blueprint.accentColor.withValues(alpha: 0.75),
            blueprint.floorSecondary,
          ],
        ).createShader(rugRect.outerRect),
    );
    canvas.drawRRect(
      rugRect,
      Paint()
        ..color = const Color(0xFFFBBF24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    final rightRole = Character3DRenderer.resolveRole(
      blueprint.leadScientistOrPartner,
    );

    Character3DRenderer.paintCharacter3D(
      canvas: canvas,
      baseCenter: Offset(leftX, stageY),
      scale: 1.5,
      role: CharacterVisualRole.bob,
      facingRight: true,
      talkAmount: talkPulse > 0.0 ? talkPulse : 0.65,
      showNameTag: true,
      nameTagText: 'Bob',
    );

    Character3DRenderer.paintCharacter3D(
      canvas: canvas,
      baseCenter: Offset(rightX, stageY),
      scale: 1.5,
      role: rightRole,
      facingRight: false,
      talkAmount: talkPulse > 0.0 ? talkPulse * 0.5 : 0.0,
      showNameTag: true,
      nameTagText: blueprint.leadScientistOrPartner,
    );
  }

  void _draw3DFloorSlab(
    Canvas canvas,
    Size size,
    Offset center,
    double scale,
  ) {
    final w = (160.0 * scale).clamp(130.0, size.width * 0.9);
    final h = (96.0 * scale).clamp(76.0, size.height * 0.42);
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + 18),
        width: w,
        height: h,
      ),
      const Radius.circular(14),
    );
    canvas.drawRRect(
      rect,
      Paint()..color = blueprint.floorPrimary.withValues(alpha: 0.45),
    );
    canvas.drawRRect(
      rect,
      Paint()
        ..color = blueprint.accentColor.withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  void _draw3DLootItem(
    Canvas canvas,
    Offset center,
    double scale,
    Color color,
  ) {
    final r = 13.0 * scale;
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, 8 * scale),
        width: r * 1.8,
        height: r * 0.65,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );
    final gem = Path()
      ..moveTo(center.dx, center.dy - r)
      ..lineTo(center.dx + r * 0.9, center.dy)
      ..lineTo(center.dx, center.dy + r * 0.85)
      ..lineTo(center.dx - r * 0.9, center.dy)
      ..close();
    canvas.drawPath(gem, Paint()..color = color);
    canvas.drawPath(
      gem,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  void _draw3DExitPad(Canvas canvas, Offset center, double scale) {
    final pad = Rect.fromCenter(
      center: center,
      width: 62.0 * scale,
      height: 26.0 * scale,
    );
    canvas.drawOval(
      pad,
      Paint()..color = const Color(0xFF10B981).withValues(alpha: 0.38),
    );
    canvas.drawOval(
      pad,
      Paint()
        ..color = const Color(0xFF34D399)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
  }

  void _draw3DDiplomaCard(Canvas canvas, Offset center, double scale) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center,
        width: 76.0 * scale,
        height: 46.0 * scale,
      ),
      const Radius.circular(6),
    );
    canvas.drawRRect(rect, Paint()..color = const Color(0xFFFEF3C7));
    canvas.drawRRect(
      rect,
      Paint()
        ..color = const Color(0xFFD97706)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
  }

  @override
  bool shouldRepaint(covariant _RobberyBob3DScenePainter oldDelegate) {
    return oldDelegate.snapshot != snapshot ||
        oldDelegate.blueprint != blueprint ||
        oldDelegate.meshes != meshes ||
        oldDelegate.camera != camera ||
        oldDelegate.faceToFaceMode != faceToFaceMode ||
        oldDelegate.grabPulse != grabPulse ||
        oldDelegate.talkPulse != talkPulse;
  }
}
