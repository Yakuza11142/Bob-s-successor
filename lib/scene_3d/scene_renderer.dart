import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../app_contracts.dart';
import '../campaign/chapter_catalog.dart';
import 'character_3d_painter.dart';
import 'scene_meshes.dart';

class PureCodeSceneCanvas extends StatefulWidget {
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
  State<PureCodeSceneCanvas> createState() => _PureCodeSceneCanvasState();
}

class _PureCodeSceneCanvasState extends State<PureCodeSceneCanvas>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loopController;

  @override
  void initState() {
    super.initState();
    _loopController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _loopController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safe = widget.snapshot.sanitize();
    final blueprint = ChapterCatalog.blueprintFor(safe.chapter);
    final meshes = widget.faceToFaceMode
        ? SceneMeshBuilder.buildFaceToFaceStageMeshes(safe.preMissionLine)
        : SceneMeshBuilder.buildWorldMeshes(safe);

    return AnimatedBuilder(
      animation: _loopController,
      builder: (context, _) {
        final animTime = _loopController.value * 12.0 * math.pi;
        return CustomPaint(
          painter: _RobberyBob3DScenePainter(
            snapshot: safe,
            blueprint: blueprint,
            meshes: meshes,
            camera: widget.camera,
            faceToFaceMode: widget.faceToFaceMode,
            grabPulse: widget.grabPulse,
            talkPulse: widget.talkPulse,
            animTime: animTime,
          ),
          child: const SizedBox.expand(),
        );
      },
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
  final double animTime;

  _RobberyBob3DScenePainter({
    required this.snapshot,
    required this.blueprint,
    required this.meshes,
    required this.camera,
    required this.faceToFaceMode,
    required this.grabPulse,
    required this.talkPulse,
    required this.animTime,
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

    for (int i = 0; i < projectedEntries.length; i++) {
      final entry = projectedEntries[i];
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
        final isBob = role == CharacterVisualRole.bob;
        final isEnemy = role == CharacterVisualRole.securityGuard ||
            role == CharacterVisualRole.fastAgent ||
            role == CharacterVisualRole.heavyGuard ||
            role == CharacterVisualRole.guardDog ||
            role == CharacterVisualRole.securityDrone;

        final dxFromCamera = mesh.position.x - camera.position.x;
        final patrolWave = math.sin(animTime * 0.5 + i * 1.4);
        final facingRight = isBob
            ? (dxFromCamera >= -0.05)
            : (dxFromCamera.abs() > 0.15 ? dxFromCamera >= 0 : patrolWave >= 0);

        final walkPhase = animTime * (isBob ? 1.65 : 1.35) + i * 1.15;
        final autoGrab = isBob
            ? (grabPulse > 0.0
                ? grabPulse
                : (snapshot.baggedCount > 0
                    ? math.max(0.0, math.sin(animTime * 0.7)) * 0.35
                    : 0.0))
            : 0.0;

        if (isEnemy) {
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(pt.sx, pt.sy + 6 * depthScale),
              width: 96 * depthScale,
              height: 44 * depthScale,
            ),
            Paint()
              ..shader = RadialGradient(
                colors: [
                  const Color(0xFFFACC15).withValues(alpha: 0.30),
                  const Color(0xFFFACC15).withValues(alpha: 0.0),
                ],
              ).createShader(
                Rect.fromCircle(
                  center: Offset(pt.sx, pt.sy + 6 * depthScale),
                  radius: 48 * depthScale,
                ),
              ),
          );
        }

        Character3DRenderer.paintCharacter3D(
          canvas: canvas,
          baseCenter: Offset(pt.sx, pt.sy),
          scale: depthScale.clamp(0.72, 1.55),
          role: role,
          facingRight: facingRight,
          yawAngle: dxFromCamera * 0.08,
          walkPhase: walkPhase,
          grabAmount: autoGrab,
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

    final activeTalk = talkPulse > 0.0 ? talkPulse : 0.75;

    Character3DRenderer.paintCharacter3D(
      canvas: canvas,
      baseCenter: Offset(leftX, stageY),
      scale: 1.5,
      role: CharacterVisualRole.bob,
      facingRight: true,
      walkPhase: animTime * 0.55,
      talkAmount: activeTalk,
      showNameTag: true,
      nameTagText: 'Bob',
    );

    Character3DRenderer.paintCharacter3D(
      canvas: canvas,
      baseCenter: Offset(rightX, stageY),
      scale: 1.5,
      role: rightRole,
      facingRight: false,
      walkPhase: animTime * 0.5 + 1.2,
      talkAmount: activeTalk * 0.65,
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
    final depthDy = 10.0 * scale;
    final topRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + 14 * scale),
        width: w,
        height: h,
      ),
      const Radius.circular(14),
    );
    final botRect = RRect.fromRectAndRadius(
      topRect.outerRect.translate(0, depthDy),
      const Radius.circular(14),
    );
    canvas.drawRRect(
      botRect,
      Paint()..color = blueprint.floorSecondary.withValues(alpha: 0.65),
    );
    canvas.drawRRect(
      topRect,
      Paint()..color = blueprint.floorPrimary.withValues(alpha: 0.52),
    );
    canvas.drawRRect(
      topRect,
      Paint()
        ..color = blueprint.accentColor.withValues(alpha: 0.45)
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
    final bobOffset = math.sin(animTime * 1.4) * 3.0 * scale;
    final r = 13.5 * scale;
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, 9 * scale),
        width: r * 1.9,
        height: r * 0.7,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.36),
    );

    final c = center.translate(0, bobOffset);
    final leftFacet = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx - r * 0.95, c.dy - r * 0.1)
      ..lineTo(c.dx, c.dy + r * 0.9)
      ..close();
    final rightFacet = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r * 0.95, c.dy - r * 0.1)
      ..lineTo(c.dx, c.dy + r * 0.9)
      ..close();

    canvas.drawPath(
      leftFacet,
      Paint()..color = color.withValues(alpha: 0.78),
    );
    canvas.drawPath(rightFacet, Paint()..color = color);
    canvas.drawPath(
      rightFacet,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  void _draw3DExitPad(Canvas canvas, Offset center, double scale) {
    final pulse = 1.0 + 0.06 * math.sin(animTime * 1.6);
    final outer = Rect.fromCenter(
      center: center,
      width: 66.0 * scale * pulse,
      height: 28.0 * scale * pulse,
    );
    final inner = Rect.fromCenter(
      center: center.translate(0, -3.5 * scale),
      width: 52.0 * scale * pulse,
      height: 21.0 * scale * pulse,
    );
    canvas.drawOval(
      outer,
      Paint()..color = const Color(0xFF065F46).withValues(alpha: 0.55),
    );
    canvas.drawOval(
      inner,
      Paint()..color = const Color(0xFF10B981).withValues(alpha: 0.42),
    );
    canvas.drawOval(
      inner,
      Paint()
        ..color = const Color(0xFF34D399)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
  }

  void _draw3DDiplomaCard(Canvas canvas, Offset center, double scale) {
    final shadowRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center.translate(3 * scale, 4 * scale),
        width: 76.0 * scale,
        height: 46.0 * scale,
      ),
      const Radius.circular(6),
    );
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center,
        width: 76.0 * scale,
        height: 46.0 * scale,
      ),
      const Radius.circular(6),
    );
    canvas.drawRRect(
      shadowRect,
      Paint()..color = Colors.black.withValues(alpha: 0.35),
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
        oldDelegate.talkPulse != talkPulse ||
        oldDelegate.animTime != animTime;
  }
}
