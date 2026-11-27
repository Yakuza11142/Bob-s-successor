import 'dart:math' as math;
import '../app_contracts.dart';
import 'scene_meshes.dart';

class SmoothChapterPreviewRig {
  double _phase = 0.0;
  bool smoothEnabled;

  SmoothChapterPreviewRig({this.smoothEnabled = true});

  void advance(double dt) {
    final safeDt = dt.isFinite ? dt.clamp(0.0, 0.1) : 0.0;
    if (!smoothEnabled) return;
    _phase = (_phase + safeDt * 0.85) % (math.pi * 2.0);
  }

  PureCodeCamera computePreviewCamera(LevelSnapshot snapshot) {
    final center = Vec3(
      (snapshot.playerPos.x + snapshot.extractionPos.x) * 0.5,
      1.2,
      (snapshot.playerPos.y + snapshot.extractionPos.y) * 0.5,
    );

    if (!smoothEnabled) {
      return PureCodeCamera(
        position: Vec3(center.x, 18.0, center.z + 16.0),
        target: center,
      );
    }

    // Smooth chapter sweep without jerky jumps
    final radius = 15.0 + ((snapshot.chapter % 5) * 1.4);
    final camX = center.x + math.cos(_phase) * radius;
    final camZ = center.z + math.sin(_phase) * radius;
    const camY = 14.5;

    return PureCodeCamera(
      position: Vec3(camX, camY, camZ),
      target: center,
    );
  }

  PureCodeCamera computeGameplayCamera(LevelSnapshot snapshot) {
    final px = snapshot.playerPos.x;
    final py = snapshot.playerPos.y;
    return PureCodeCamera(
      position: Vec3(px, 13.5, py + 11.5),
      target: Vec3(px, 1.0, py),
    );
  }

  PureCodeCamera computeFaceToFaceCamera() {
    final sway = smoothEnabled ? math.sin(_phase) * 0.35 : 0.0;
    return PureCodeCamera(
      position: Vec3(sway, 2.2, 6.2),
      target: const Vec3(0.0, 1.5, 0.0),
      fovScale: 480.0,
    );
  }
}
