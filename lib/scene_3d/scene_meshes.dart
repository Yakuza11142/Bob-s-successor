import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../app_contracts.dart';

class Vec3 {
  final double x;
  final double y;
  final double z;

  const Vec3(this.x, this.y, this.z);

  Vec3 operator +(Vec3 other) => Vec3(x + other.x, y + other.y, z + other.z);
  Vec3 operator -(Vec3 other) => Vec3(x - other.x, y - other.y, z - other.z);
  Vec3 scale(double s) => Vec3(x * s, y * s, z * s);
}

class ProceduralMesh {
  final String id;
  final String kind;
  final Vec3 position;
  final Vec3 scale;
  final Color color;
  final double yaw;

  const ProceduralMesh({
    required this.id,
    required this.kind,
    required this.position,
    required this.scale,
    required this.color,
    this.yaw = 0.0,
  });
}

class SceneMeshBuilder {
  static Color accentForTheme(String theme) {
    final lower = theme.toLowerCase();
    if (lower.contains('lab') || lower.contains('cyber') || lower.contains('quantum')) {
      return const Color(0xFF2EC4B6);
    }
    if (lower.contains('mafioso') || lower.contains('crimson') || lower.contains('cinder')) {
      return const Color(0xFFE63946);
    }
    if (lower.contains('omega') || lower.contains('citadel') || lower.contains('aegis')) {
      return const Color(0xFFFFB703);
    }
    if (lower.contains('haunting') || lower.contains('phantom') || lower.contains('catacomb')) {
      return const Color(0xFF9B5DE5);
    }
    return const Color(0xFF3A86FF);
  }

  static List<ProceduralMesh> buildWorldMeshes(LevelSnapshot snapshot) {
    final safe = snapshot.sanitize();
    final themeColor = accentForTheme(safe.chapterTheme);
    final meshes = <ProceduralMesh>[];

    // Arena floor slab & perimeter walls (30x30 units)
    meshes.add(
      const ProceduralMesh(
        id: 'arena_floor',
        kind: 'floor_slab',
        position: Vec3(15.0, 0.0, 15.0),
        scale: Vec3(30.0, 0.4, 30.0),
        color: Color(0xFF1A2232),
      ),
    );

    meshes.add(
      ProceduralMesh(
        id: 'extraction_pad',
        kind: 'extraction_zone',
        position: Vec3(safe.extractionPos.x, 0.15, safe.extractionPos.y),
        scale: Vec3(safe.extractionRadius * 2.0, 0.2, safe.extractionRadius * 2.0),
        color: safe.inExtractionZone
            ? const Color(0xFF06D6A0)
            : themeColor.withValues(alpha: 0.55),
      ),
    );

    // Gimmick props built purely in code (doors, windows, fences, conveyors, portals, lasers, hiding spots)
    if (safe.activeGimmicks['doors'] == true) {
      meshes.add(
        ProceduralMesh(
          id: 'gimmick_door_1',
          kind: 'door_frame',
          position: const Vec3(9.0, 1.4, 6.0),
          scale: const Vec3(2.2, 2.8, 0.35),
          color: themeColor,
        ),
      );
    }
    if (safe.activeGimmicks['hidingSpots'] == true) {
      meshes.add(
        const ProceduralMesh(
          id: 'gimmick_hiding_closet',
          kind: 'hiding_spot',
          position: const Vec3(5.0, 1.2, 4.0),
          scale: const Vec3(1.5, 2.4, 1.5),
          color: Color(0xFF457B9D),
        ),
      );
    }
    if (safe.activeGimmicks['lasers'] == true) {
      meshes.add(
        const ProceduralMesh(
          id: 'gimmick_laser_gate',
          kind: 'laser_beam',
          position: const Vec3(16.0, 1.1, 12.0),
          scale: const Vec3(0.18, 0.18, 5.0),
          color: Color(0xFFFF2A55),
        ),
      );
    }
    if (safe.activeGimmicks['portals'] == true) {
      meshes.add(
        const ProceduralMesh(
          id: 'gimmick_portal_ring',
          kind: 'portal_node',
          position: const Vec3(19.0, 1.3, 8.0),
          scale: const Vec3(1.8, 2.6, 0.4),
          color: Color(0xFF00BBF9),
        ),
      );
    }

    // Loot nodes (including Golden Scepter on 1-1 and Final Omega Crown on 60-20)
    for (final item in safe.lootItems) {
      if (item.inBag || item.extracted) continue;
      final isSpecial = item.label.contains('Golden Scepter') ||
          item.label.contains('Final Omega Crown');
      meshes.add(
        ProceduralMesh(
          id: 'loot_${item.id}',
          kind: isSpecial ? 'crown_or_scepter' : 'loot_crate',
          position: Vec3(item.position.x, 0.85, item.position.y),
          scale: isSpecial
              ? const Vec3(1.1, 1.6, 1.1)
              : const Vec3(0.9, 0.9, 0.9),
          color: isSpecial ? const Color(0xFFFFD166) : const Color(0xFFF4A261),
        ),
      );
    }

    // Player thief mesh (Bob)
    meshes.add(
      ProceduralMesh(
        id: 'player_bob',
        kind: 'thief_rig',
        position: Vec3(safe.playerPos.x, 1.0, safe.playerPos.y),
        scale: const Vec3(1.0, 2.0, 1.0),
        color: const Color(0xFFEF476F),
      ),
    );

    // MAX NPC guard meshes (0 in Chapter 1 Level 1)
    for (final guard in safe.guards) {
      final alertRatio = (guard.alertMeter / 100.0).clamp(0.0, 1.0);
      final guardColor = Color.lerp(
        const Color(0xFF8D99AE),
        const Color(0xFFFF0054),
        alertRatio,
      )!;
      meshes.add(
        ProceduralMesh(
          id: 'guard_${guard.id}',
          kind: 'max_npc_rig',
          position: Vec3(guard.position.x, 1.05, guard.position.y),
          scale: const Vec3(1.05, 2.1, 1.05),
          color: guardColor,
          yaw: guard.facingAngle,
        ),
      );
    }

    return meshes;
  }

  static List<ProceduralMesh> buildFaceToFaceStageMeshes(PreMissionSceneLine line) {
    final list = <ProceduralMesh>[
      ProceduralMesh(
        id: 'stage_speaker_primary_${line.primarySpeaker}',
        kind: 'character_bust',
        position: const Vec3(-2.4, 1.2, 0.0),
        scale: const Vec3(1.4, 2.4, 1.2),
        color: line.primarySpeaker == 'Nickie Heisst'
            ? const Color(0xFF2EC4B6)
            : const Color(0xFFFFB703),
      ),
      ProceduralMesh(
        id: 'stage_speaker_secondary_${line.secondarySpeaker}',
        kind: 'character_bust',
        position: const Vec3(2.4, 1.2, 0.0),
        scale: const Vec3(1.4, 2.4, 1.2),
        color: line.secondarySpeaker == 'Nickie Heisst'
            ? const Color(0xFF2EC4B6)
            : (line.secondarySpeaker == 'Professor Vane'
                ? const Color(0xFF9B5DE5)
                : const Color(0xFF3A86FF)),
      ),
    ];

    if (line.showProfessorDiplomas) {
      for (int i = 0; i < line.diplomaTitles.length; i++) {
        list.add(
          ProceduralMesh(
            id: 'vane_diploma_scroll_$i',
            kind: 'diploma_certificate',
            position: Vec3(1.4, 1.6 + i * 0.45, 0.8),
            scale: const Vec3(1.2, 0.35, 0.12),
            color: const Color(0xFFFFD166),
          ),
        );
      }
    }
    return list;
  }
}

class ProjectedPoint {
  final double sx;
  final double sy;
  final double depth;
  final bool visible;

  const ProjectedPoint(this.sx, this.sy, this.depth, this.visible);
}

class PureCodeCamera {
  final Vec3 position;
  final Vec3 target;
  final double fovScale;

  const PureCodeCamera({
    required this.position,
    required this.target,
    this.fovScale = 420.0,
  });

  ProjectedPoint project(Vec3 worldPoint, Size viewport) {
    final dx = worldPoint.x - position.x;
    final dy = worldPoint.y - position.y;
    final dz = worldPoint.z - position.z;

    // Look along forward vector from camera position to target
    final fx = target.x - position.x;
    final fy = target.y - position.y;
    final fz = target.z - position.z;
    final fLen = math.max(0.001, math.sqrt(fx * fx + fy * fy + fz * fz));
    final fwdX = fx / fLen;
    final fwdY = fy / fLen;
    final fwdZ = fz / fLen;

    // World up = (0, 1, 0)
    var rightX = fwdY * 0.0 - fwdZ * 1.0;
    var rightY = fwdZ * 0.0 - fwdX * 0.0;
    var rightZ = fwdX * 1.0 - fwdY * 0.0;
    final rLen = math.max(0.001, math.sqrt(rightX * rightX + rightY * rightY + rightZ * rightZ));
    rightX /= rLen;
    rightY /= rLen;
    rightZ /= rLen;

    final upX = rightY * fwdZ - rightZ * fwdY;
    final upY = rightZ * fwdX - rightX * fwdZ;
    final upZ = rightX * fwdY - rightY * fwdX;

    final camX = dx * rightX + dy * rightY + dz * rightZ;
    final camY = dx * upX + dy * upY + dz * upZ;
    final camZ = dx * fwdX + dy * fwdY + dz * fwdZ;

    if (camZ <= 0.4) {
      return ProjectedPoint(viewport.width * 0.5, viewport.height * 0.5, camZ, false);
    }

    final factor = fovScale / camZ;
    final sx = viewport.width * 0.5 + camX * factor;
    final sy = viewport.height * 0.5 - camY * factor;
    return ProjectedPoint(sx, sy, camZ, true);
  }
}
