import 'dart:math' as math;
import 'package:flutter/material.dart';

enum CharacterVisualRole {
  bob,
  nickieHeisst,
  professorVane,
  mateoSilva,
  elenaRostova,
  marcusVance,
  soraTakahashi,
  landlord,
  securityGuard,
  fastAgent,
  heavyGuard,
  guardDog,
  securityDrone,
}

class Character3DRenderer {
  static CharacterVisualRole resolveRole(String nameOrKind) {
    final key = nameOrKind.toLowerCase();
    if (key.contains('bob') || key == 'player') {
      return CharacterVisualRole.bob;
    }
    if (key.contains('nickie') || key.contains('heisst')) {
      return CharacterVisualRole.nickieHeisst;
    }
    if (key.contains('vane') || key.contains('professor')) {
      return CharacterVisualRole.professorVane;
    }
    if (key.contains('mateo') || key.contains('silva')) {
      return CharacterVisualRole.mateoSilva;
    }
    if (key.contains('elena') || key.contains('rostova') || key.contains('scientist')) {
      return CharacterVisualRole.elenaRostova;
    }
    if (key.contains('marcus') || key.contains('vance')) {
      return CharacterVisualRole.marcusVance;
    }
    if (key.contains('sora') || key.contains('takahashi')) {
      return CharacterVisualRole.soraTakahashi;
    }
    if (key.contains('landlord') || key.contains('boss') || key.contains('owner')) {
      return CharacterVisualRole.landlord;
    }
    if (key.contains('dog') || key.contains('hound') || key.contains('k9')) {
      return CharacterVisualRole.guardDog;
    }
    if (key.contains('drone') || key.contains('wraith') || key.contains('bot')) {
      return CharacterVisualRole.securityDrone;
    }
    if (key.contains('heavy') || key.contains('elite') || key.contains('juggernaut')) {
      return CharacterVisualRole.heavyGuard;
    }
    if (key.contains('fast') || key.contains('agent')) {
      return CharacterVisualRole.fastAgent;
    }
    return CharacterVisualRole.securityGuard;
  }

  static void paintCharacter3D({
    required Canvas canvas,
    required Offset baseCenter,
    required double scale,
    required CharacterVisualRole role,
    bool facingRight = true,
    double yawAngle = 0.0,
    double walkPhase = 0.0,
    double grabAmount = 0.0,
    double talkAmount = 0.0,
    bool showNameTag = false,
    String nameTagText = '',
    double alertRatio = 0.0,
  }) {
    if (role == CharacterVisualRole.guardDog) {
      _paintGuardDog3D(
        canvas: canvas,
        baseCenter: baseCenter,
        scale: scale,
        facingRight: facingRight,
        walkPhase: walkPhase,
        alertRatio: alertRatio,
        showNameTag: showNameTag,
        nameTagText: nameTagText,
      );
      return;
    }
    if (role == CharacterVisualRole.securityDrone) {
      _paintSecurityDrone3D(
        canvas: canvas,
        baseCenter: baseCenter,
        scale: scale,
        facingRight: facingRight,
        walkPhase: walkPhase,
        alertRatio: alertRatio,
        showNameTag: showNameTag,
        nameTagText: nameTagText,
      );
      return;
    }

    final yaw = yawAngle.isFinite ? yawAngle : 0.0;
    final dir = (facingRight ? 1.0 : -1.0) * (math.cos(yaw) >= 0 ? 1.0 : -1.0);
    final depthFore = math.sin(yaw) * 4.5 * scale;
    final grab = grabAmount.clamp(0.0, 1.0);
    final talk = talkAmount.clamp(0.0, 1.0);
    final isMoving = walkPhase.abs() > 0.001;
    final isHeavy = role == CharacterVisualRole.heavyGuard ||
        role == CharacterVisualRole.landlord;
    final widthMult = isHeavy ? 1.18 : 1.0;

    final stride = isMoving ? math.sin(walkPhase) * 4.8 * scale : 0.0;
    final stepBob =
        isMoving ? (1.0 - math.cos(walkPhase * 2.0).abs()) * 2.6 * scale : 0.0;
    final bodyLean = (isMoving ? 2.0 * scale : 0.0) + (grab * 4.8 * scale);
    final talkClock = isMoving ? walkPhase : talk * 8.0;
    final talkNod =
        talk > 0.01 ? math.sin(talkClock * 2.4) * 1.9 * scale * talk : 0.0;
    final mouthOpen = talk > 0.01
        ? (0.5 + 0.5 * math.sin(talkClock * 4.8)) * 2.5 * scale * talk
        : 0.0;
    final palette = _paletteFor(role);

    // 1. 3D Circular Stand Disc + Grounded Shadow
    final standRect = Rect.fromCenter(
      center: Offset(baseCenter.dx, baseCenter.dy + 3.5 * scale),
      width: 58.0 * scale * widthMult,
      height: 16.0 * scale,
    );
    canvas.drawOval(
      standRect.shift(Offset(0, 3.5 * scale)),
      Paint()..color = Colors.black.withValues(alpha: 0.44),
    );
    canvas.drawOval(
      standRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF9CA3AF), Color(0xFF6B7280), Color(0xFF374151)],
        ).createShader(standRect),
    );
    canvas.drawOval(
      standRect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * scale,
    );

    if (alertRatio > 0.05) {
      final ringColor = alertRatio >= 0.8
          ? const Color(0xFFEF4444)
          : const Color(0xFFF59E0B);
      canvas.drawOval(
        standRect.inflate(6.5 * scale),
        Paint()
          ..color = ringColor.withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2 * scale,
      );
    }

    // 2. Articulated 3D Legs (Hip -> Knee -> Ankle -> Sock & Footwear)
    void drawLeg({
      required double xOffset,
      required double zOffset,
      required double swing,
    }) {
      final hip = Offset(
        baseCenter.dx + (xOffset * scale * widthMult) + (bodyLean * 0.25 * dir) + zOffset,
        baseCenter.dy - 38.0 * scale - stepBob * 0.4,
      );
      final knee = Offset(
        baseCenter.dx +
            (xOffset * widthMult + dir * 1.3) * scale +
            swing * 0.58 * dir +
            bodyLean * 0.15 * dir +
            zOffset,
        baseCenter.dy - 21.0 * scale - stepBob * 0.22,
      );
      final ankle = Offset(
        baseCenter.dx + xOffset * scale * widthMult + swing * dir + zOffset,
        baseCenter.dy - 5.5 * scale,
      );

      canvas.drawLine(
        hip,
        knee,
        Paint()
          ..color = palette.pantsColor
          ..strokeWidth = (isHeavy ? 10.6 : 9.2) * scale
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        knee,
        ankle,
        Paint()
          ..color = palette.pantsColor.withValues(alpha: 0.92)
          ..strokeWidth = (isHeavy ? 9.2 : 8.0) * scale
          ..strokeCap = StrokeCap.round,
      );

      if (palette.hasWhiteSocks) {
        canvas.drawLine(
          Offset(ankle.dx, ankle.dy - 4.5 * scale),
          Offset(ankle.dx, ankle.dy + 1.0 * scale),
          Paint()
            ..color = const Color(0xFFF3F4F6)
            ..strokeWidth = 7.4 * scale
            ..strokeCap = StrokeCap.round,
        );
      }

      final shoeRect = Rect.fromCenter(
        center: Offset(ankle.dx + dir * 4.4 * scale, ankle.dy + 2.2 * scale),
        width: 16.0 * scale,
        height: 6.8 * scale,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(shoeRect, Radius.circular(3.4 * scale)),
        Paint()..color = palette.shoeColor,
      );
      if (palette.hasWhiteSole) {
        canvas.drawLine(
          Offset(shoeRect.left + 2.0 * scale, shoeRect.bottom - 1.1 * scale),
          Offset(shoeRect.right - 2.0 * scale, shoeRect.bottom - 1.1 * scale),
          Paint()
            ..color = Colors.white
            ..strokeWidth = 2.2 * scale,
        );
        canvas.drawLine(
          Offset(shoeRect.center.dx - 2.0 * scale, shoeRect.top + 1.8 * scale),
          Offset(shoeRect.center.dx + 3.0 * scale, shoeRect.top + 1.8 * scale),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.85)
            ..strokeWidth = 1.3 * scale,
        );
      }
    }

    drawLeg(xOffset: -5.8, zOffset: -depthFore * 0.25, swing: -stride);
    drawLeg(xOffset: 5.8, zOffset: depthFore * 0.25, swing: stride);

    // 3. Volumetric 3D Torso with Role-Specific Clothing & Accessories
    final torsoCenter = Offset(
      baseCenter.dx + bodyLean * 0.55 * dir,
      baseCenter.dy - 52.0 * scale - stepBob,
    );
    final torsoW = 26.5 * scale * widthMult;
    final torsoH = 28.5 * scale;
    final sideDepthX = -dir * 7.5 * scale;
    final sideDepthY = -4.2 * scale;
    final torsoRect = Rect.fromCenter(
      center: torsoCenter,
      width: torsoW,
      height: torsoH,
    );
    final torsoRRect = RRect.fromRectAndRadius(
      torsoRect,
      Radius.circular(9.0 * scale),
    );

    canvas.save();
    canvas.translate(torsoCenter.dx, torsoCenter.dy);
    canvas.rotate((isMoving ? 0.045 * dir : 0.0) + (grab * 0.14 * dir));
    canvas.translate(-torsoCenter.dx, -torsoCenter.dy);

    final sideWall = Path()
      ..moveTo(
        dir > 0 ? torsoRect.right - 2 * scale : torsoRect.left + 2 * scale,
        torsoRect.top + 5 * scale,
      )
      ..lineTo(
        (dir > 0 ? torsoRect.right - 2 * scale : torsoRect.left + 2 * scale) +
            sideDepthX,
        torsoRect.top + 5 * scale + sideDepthY,
      )
      ..lineTo(
        (dir > 0 ? torsoRect.right - 2 * scale : torsoRect.left + 2 * scale) +
            sideDepthX,
        torsoRect.bottom - 4 * scale + sideDepthY,
      )
      ..lineTo(
        dir > 0 ? torsoRect.right - 2 * scale : torsoRect.left + 2 * scale,
        torsoRect.bottom - 4 * scale,
      )
      ..close();
    canvas.drawPath(
      sideWall,
      Paint()..color = palette.torsoPrimary.withValues(alpha: 0.72),
    );

    canvas.save();
    canvas.clipRRect(torsoRRect);
    if (role == CharacterVisualRole.bob) {
      const stripeCount = 5;
      final stripeH = torsoRect.height / stripeCount;
      for (int i = 0; i < stripeCount; i++) {
        canvas.drawRect(
          Rect.fromLTWH(
            torsoRect.left,
            torsoRect.top + i * stripeH,
            torsoRect.width,
            stripeH + 0.5,
          ),
          Paint()
            ..color = i.isEven
                ? const Color(0xFF14161B)
                : const Color(0xFFFAFAFA),
        );
      }
    } else {
      canvas.drawRect(torsoRect, Paint()..color = palette.torsoPrimary);

      if (role == CharacterVisualRole.professorVane ||
          role == CharacterVisualRole.elenaRostova ||
          role == CharacterVisualRole.landlord) {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(torsoCenter.dx + dir * 2.0 * scale, torsoCenter.dy),
            width: 8.5 * scale,
            height: torsoRect.height,
          ),
          Paint()..color = palette.torsoAccent,
        );
      } else if (role == CharacterVisualRole.mateoSilva ||
          role == CharacterVisualRole.soraTakahashi ||
          role == CharacterVisualRole.marcusVance) {
        // Vertical tech stripe + chest pocket/panel
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(torsoCenter.dx + dir * 4.5 * scale, torsoCenter.dy),
            width: 4.5 * scale,
            height: torsoRect.height,
          ),
          Paint()..color = palette.torsoAccent,
        );
        canvas.drawRect(
          Rect.fromLTWH(
            torsoRect.left,
            torsoRect.bottom - 5.5 * scale,
            torsoRect.width,
            4.2 * scale,
          ),
          Paint()..color = const Color(0xFF090D16),
        );
      } else {
        // Guards & tactical agents: utility belt + chest badge/plate
        canvas.drawRect(
          Rect.fromLTWH(
            torsoRect.left,
            torsoRect.bottom - 6.0 * scale,
            torsoRect.width,
            4.5 * scale,
          ),
          Paint()..color = const Color(0xFF090D16),
        );
        canvas.drawCircle(
          Offset(torsoCenter.dx + dir * 5.2 * scale, torsoRect.top + 8.5 * scale),
          2.6 * scale,
          Paint()..color = palette.torsoAccent,
        );
      }
    }

    canvas.drawRect(
      torsoRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.24),
            Colors.transparent,
            Colors.black.withValues(alpha: 0.36),
          ],
        ).createShader(torsoRect),
    );
    canvas.restore();

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(torsoCenter.dx, torsoRect.top + 1.0 * scale),
          width: 14.5 * scale * widthMult,
          height: 6.2 * scale,
        ),
        Radius.circular(3.2 * scale),
      ),
      Paint()..color = palette.collarColor,
    );
    canvas.restore();

    // 4. Both Arms, Hands & Role Props (Scroll / Gold Cane)
    final shoulderAnchor = Offset(
      torsoCenter.dx + dir * 9.5 * scale * widthMult,
      torsoCenter.dy - 8.5 * scale,
    );
    final backShoulderAnchor = Offset(
      torsoCenter.dx - dir * 8.5 * scale * widthMult,
      torsoCenter.dy - 8.0 * scale,
    );

    final backHand = Offset(
      backShoulderAnchor.dx + stride * 0.75 * dir,
      backShoulderAnchor.dy + 17.5 * scale,
    );
    canvas.drawLine(
      backShoulderAnchor,
      backHand,
      Paint()
        ..color = palette.sleeveColor.withValues(alpha: 0.85)
        ..strokeWidth = (isHeavy ? 8.2 : 6.8) * scale
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      backHand,
      3.8 * scale,
      Paint()..color = palette.skinShadow,
    );

    final reachX = grab * 14.5 * scale * dir;
    final reachY = -grab * 5.0 * scale;
    final frontHand = Offset(
      shoulderAnchor.dx - stride * 0.85 * dir + reachX,
      shoulderAnchor.dy + 18.0 * scale + reachY,
    );
    canvas.drawLine(
      shoulderAnchor,
      frontHand,
      Paint()
        ..color = palette.sleeveColor
        ..strokeWidth = (isHeavy ? 9.0 : 7.6) * scale
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      frontHand,
      4.4 * scale,
      Paint()..color = palette.skinHighlight,
    );

    if (role == CharacterVisualRole.professorVane) {
      final scrollRect = Rect.fromCenter(
        center: Offset(frontHand.dx + dir * 4.5 * scale, frontHand.dy),
        width: 14.5 * scale,
        height: 4.5 * scale,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(scrollRect, Radius.circular(2.0 * scale)),
        Paint()..color = const Color(0xFFFEF3C7),
      );
      canvas.drawRect(
        Rect.fromCenter(
          center: scrollRect.center,
          width: 2.5 * scale,
          height: 5.0 * scale,
        ),
        Paint()..color = const Color(0xFFDC2626),
      );
    } else if (role == CharacterVisualRole.landlord) {
      // Gold-tipped walking cane
      canvas.drawLine(
        frontHand,
        Offset(frontHand.dx + dir * 3.0 * scale, baseCenter.dy + 2.0 * scale),
        Paint()
          ..color = const Color(0xFF451A03)
          ..strokeWidth = 3.2 * scale
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        frontHand,
        3.5 * scale,
        Paint()..color = const Color(0xFFFBBF24),
      );
    }

    // 5. 3D Shaded Head, Eyewear/Visors, Hair & Headgear
    final headCenter = Offset(
      torsoCenter.dx + bodyLean * 0.45 * dir + grab * 2.5 * scale * dir,
      torsoCenter.dy - 27.0 * scale - stepBob * 0.25 + talkNod,
    );
    final headRadius = 13.0 * scale;

    canvas.drawCircle(
      headCenter,
      headRadius,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(-0.35 * dir, -0.38),
          radius: 1.15,
          colors: [palette.skinHighlight, palette.skinShadow],
        ).createShader(Rect.fromCircle(center: headCenter, radius: headRadius)),
    );

    canvas.drawCircle(
      Offset(headCenter.dx - dir * 11.8 * scale, headCenter.dy + 1.0 * scale),
      3.5 * scale,
      Paint()..color = palette.skinShadow,
    );

    if (mouthOpen > 0.2) {
      final mouthRect = Rect.fromCenter(
        center: Offset(
          headCenter.dx + dir * 4.2 * scale,
          headCenter.dy + 6.4 * scale,
        ),
        width: 5.5 * scale,
        height: mouthOpen.clamp(1.2 * scale, 3.6 * scale),
      );
      canvas.drawOval(
        mouthRect,
        Paint()..color = const Color(0xFF450A0A),
      );
    }

    if (role == CharacterVisualRole.bob) {
      final maskRect = Rect.fromCenter(
        center: Offset(
          headCenter.dx + dir * 1.5 * scale,
          headCenter.dy + 1.2 * scale,
        ),
        width: 17.5 * scale,
        height: 7.4 * scale,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(maskRect, Radius.circular(3.7 * scale)),
        Paint()..color = const Color(0xFF14161B),
      );
      canvas.drawCircle(
        Offset(headCenter.dx - dir * 2.5 * scale, headCenter.dy + 1.2 * scale),
        2.2 * scale,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        Offset(headCenter.dx + dir * 5.2 * scale, headCenter.dy + 1.2 * scale),
        2.2 * scale,
        Paint()..color = Colors.white,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(
              headCenter.dx + dir * 1.0 * scale,
              headCenter.dy - 4.0 * scale,
            ),
            width: 16.5 * scale,
            height: 3.5 * scale,
          ),
          Radius.circular(2.0 * scale),
        ),
        Paint()..color = const Color(0xFFEA580C),
      );
    } else if (role == CharacterVisualRole.soraTakahashi ||
        role == CharacterVisualRole.heavyGuard ||
        role == CharacterVisualRole.fastAgent) {
      // Tactical / AR Visor
      final visorRect = Rect.fromCenter(
        center: Offset(
          headCenter.dx + dir * 4.2 * scale,
          headCenter.dy + 0.5 * scale,
        ),
        width: 13.5 * scale,
        height: 5.2 * scale,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(visorRect, Radius.circular(2.6 * scale)),
        Paint()..color = palette.torsoAccent.withValues(alpha: 0.85),
      );
    } else {
      canvas.drawCircle(
        Offset(headCenter.dx + dir * 5.2 * scale, headCenter.dy + 0.6 * scale),
        2.0 * scale,
        Paint()..color = const Color(0xFF111827),
      );
      if (role == CharacterVisualRole.professorVane ||
          role == CharacterVisualRole.nickieHeisst ||
          role == CharacterVisualRole.elenaRostova ||
          role == CharacterVisualRole.landlord) {
        canvas.drawCircle(
          Offset(headCenter.dx + dir * 5.2 * scale, headCenter.dy + 0.6 * scale),
          4.3 * scale,
          Paint()
            ..color = palette.torsoAccent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6 * scale,
        );
      }
    }

    if (role == CharacterVisualRole.bob) {
      final beanieRect = Rect.fromCenter(
        center: Offset(headCenter.dx, headCenter.dy - 9.8 * scale),
        width: 25.0 * scale,
        height: 10.8 * scale,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(beanieRect, Radius.circular(6.8 * scale)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF4B5563), Color(0xFF1F2937)],
          ).createShader(beanieRect),
      );
    } else if (role == CharacterVisualRole.securityGuard ||
        role == CharacterVisualRole.fastAgent ||
        role == CharacterVisualRole.heavyGuard) {
      final capRect = Rect.fromCenter(
        center: Offset(headCenter.dx, headCenter.dy - 9.8 * scale),
        width: 25.5 * scale,
        height: 9.2 * scale,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(capRect, Radius.circular(5.2 * scale)),
        Paint()..color = palette.hairOrHatColor,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(
              headCenter.dx + dir * 7.8 * scale,
              headCenter.dy - 5.6 * scale,
            ),
            width: 15.5 * scale,
            height: 3.8 * scale,
          ),
          Radius.circular(2.0 * scale),
        ),
        Paint()..color = const Color(0xFF090D16),
      );
    } else if (role == CharacterVisualRole.landlord) {
      // Wide-brim formal hat
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(headCenter.dx, headCenter.dy - 8.5 * scale),
          width: 34.0 * scale,
          height: 6.5 * scale,
        ),
        Paint()..color = palette.hairOrHatColor,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(headCenter.dx, headCenter.dy - 13.0 * scale),
            width: 21.0 * scale,
            height: 10.0 * scale,
          ),
          Radius.circular(4.0 * scale),
        ),
        Paint()..color = palette.hairOrHatColor,
      );
    } else {
      canvas.drawArc(
        Rect.fromCircle(
          center: headCenter.translate(0, -1.5 * scale),
          radius: headRadius * 1.06,
        ),
        math.pi,
        math.pi,
        true,
        Paint()..color = palette.hairOrHatColor,
      );
    }

    // 6. Optional Floating Name Tag
    if (showNameTag && nameTagText.isNotEmpty) {
      final tp = TextPainter(
        text: TextSpan(
          text: nameTagText,
          style: TextStyle(
            color: Colors.white,
            fontSize: (11.5 * scale.clamp(0.85, 1.3)),
            fontWeight: FontWeight.w700,
            shadows: const [Shadow(color: Colors.black, blurRadius: 4)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          headCenter.dx - tp.width * 0.5,
          headCenter.dy - headRadius - 16.0 * scale - tp.height,
        ),
      );
    }
  }

  static void _paintGuardDog3D({
    required Canvas canvas,
    required Offset baseCenter,
    required double scale,
    required bool facingRight,
    required double walkPhase,
    required double alertRatio,
    required bool showNameTag,
    required String nameTagText,
  }) {
    final dir = facingRight ? 1.0 : -1.0;
    final isMoving = walkPhase.abs() > 0.001;
    final stride = isMoving ? math.sin(walkPhase * 1.4) * 5.0 * scale : 0.0;
    final bob = isMoving ? (1.0 - math.cos(walkPhase * 2.8).abs()) * 2.2 * scale : 0.0;

    final standRect = Rect.fromCenter(
      center: Offset(baseCenter.dx, baseCenter.dy + 3.0 * scale),
      width: 54.0 * scale,
      height: 14.0 * scale,
    );
    canvas.drawOval(
      standRect.shift(Offset(0, 3.0 * scale)),
      Paint()..color = Colors.black.withValues(alpha: 0.42),
    );
    canvas.drawOval(
      standRect,
      Paint()..color = const Color(0xFF4B5563),
    );

    if (alertRatio > 0.05) {
      canvas.drawOval(
        standRect.inflate(6.0 * scale),
        Paint()
          ..color = const Color(0xFFEF4444).withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0 * scale,
      );
    }

    // 4 animated legs
    for (final xOff in [-12.0, 11.0]) {
      final swing = xOff > 0 ? stride : -stride;
      canvas.drawLine(
        Offset(baseCenter.dx + xOff * scale * dir, baseCenter.dy - 16.0 * scale - bob),
        Offset(baseCenter.dx + xOff * scale * dir + swing * dir, baseCenter.dy - 2.0 * scale),
        Paint()
          ..color = const Color(0xFF3F2312)
          ..strokeWidth = 5.2 * scale
          ..strokeCap = StrokeCap.round,
      );
    }

    // Wagging tail
    final tailWag = math.sin(walkPhase * 3.5) * 4.0 * scale;
    canvas.drawLine(
      Offset(baseCenter.dx - 16.0 * scale * dir, baseCenter.dy - 21.0 * scale - bob),
      Offset(baseCenter.dx - 24.0 * scale * dir, baseCenter.dy - 28.0 * scale - bob + tailWag),
      Paint()
        ..color = const Color(0xFF291509)
        ..strokeWidth = 4.0 * scale
        ..strokeCap = StrokeCap.round,
    );

    // 3D Torso & Spiked Red Collar
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(baseCenter.dx, baseCenter.dy - 19.0 * scale - bob),
        width: 34.0 * scale,
        height: 15.0 * scale,
      ),
      Radius.circular(7.5 * scale),
    );
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF78350F), Color(0xFF451A03)],
        ).createShader(bodyRect.outerRect),
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(baseCenter.dx + 12.0 * scale * dir, baseCenter.dy - 21.0 * scale - bob),
        width: 5.0 * scale,
        height: 14.0 * scale,
      ),
      Paint()..color = const Color(0xFFDC2626),
    );

    // Dog Head, Snout & Pointed Ears
    final headCenter = Offset(
      baseCenter.dx + 18.0 * scale * dir,
      baseCenter.dy - 25.0 * scale - bob,
    );
    canvas.drawCircle(
      headCenter,
      8.5 * scale,
      Paint()..color = const Color(0xFF5C2B0E),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(headCenter.dx + 7.5 * scale * dir, headCenter.dy + 1.5 * scale),
          width: 10.0 * scale,
          height: 6.2 * scale,
        ),
        Radius.circular(3.0 * scale),
      ),
      Paint()..color = const Color(0xFF291509),
    );
    canvas.drawCircle(
      Offset(headCenter.dx + 3.0 * scale * dir, headCenter.dy - 1.5 * scale),
      1.8 * scale,
      Paint()..color = const Color(0xFFFACC15),
    );
  }

  static void _paintSecurityDrone3D({
    required Canvas canvas,
    required Offset baseCenter,
    required double scale,
    required bool facingRight,
    required double walkPhase,
    required double alertRatio,
    required bool showNameTag,
    required String nameTagText,
  }) {
    final dir = facingRight ? 1.0 : -1.0;
    final hoverY = math.sin(walkPhase * 1.8) * 4.5 * scale;
    final rotorSpan = (14.0 + 10.0 * math.cos(walkPhase * 9.0).abs()) * scale;

    // Ground shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(baseCenter.dx, baseCenter.dy + 2.0 * scale),
        width: 40.0 * scale,
        height: 11.0 * scale,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.38),
    );

    final hullCenter = Offset(baseCenter.dx, baseCenter.dy - 36.0 * scale + hoverY);

    // Top spinning rotor blades
    canvas.drawLine(
      Offset(hullCenter.dx - rotorSpan, hullCenter.dy - 13.0 * scale),
      Offset(hullCenter.dx + rotorSpan, hullCenter.dy - 13.0 * scale),
      Paint()
        ..color = const Color(0xFF94A3B8)
        ..strokeWidth = 2.6 * scale
        ..strokeCap = StrokeCap.round,
    );

    // 3D Spherical Metallic Drone Hull
    canvas.drawCircle(
      hullCenter,
      14.5 * scale,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.35),
          radius: 1.1,
          colors: [Color(0xFF64748B), Color(0xFF1E293B), Color(0xFF090D16)],
        ).createShader(Rect.fromCircle(center: hullCenter, radius: 14.5 * scale)),
    );

    // Glowing Scanner Lens
    final lensColor = alertRatio > 0.3
        ? const Color(0xFFEF4444)
        : const Color(0xFF38BDF8);
    canvas.drawCircle(
      Offset(hullCenter.dx + 6.5 * scale * dir, hullCenter.dy),
      4.5 * scale,
      Paint()..color = lensColor,
    );
  }

  static _RolePalette _paletteFor(CharacterVisualRole role) {
    switch (role) {
      case CharacterVisualRole.bob:
        return const _RolePalette(
          torsoPrimary: Color(0xFF14161B),
          torsoAccent: Color(0xFFFAFAFA),
          collarColor: Color(0xFFFAFAFA),
          sleeveColor: Color(0xFF14161B),
          pantsColor: Color(0xFF1E3A5F),
          shoeColor: Color(0xFF111827),
          hasWhiteSocks: true,
          hasWhiteSole: true,
          skinHighlight: Color(0xFFFFE2C8),
          skinShadow: Color(0xFFD69E76),
          hairOrHatColor: Color(0xFF374151),
        );
      case CharacterVisualRole.nickieHeisst:
        return const _RolePalette(
          torsoPrimary: Color(0xFFBE123C),
          torsoAccent: Color(0xFF38BDF8),
          collarColor: Color(0xFF1F2937),
          sleeveColor: Color(0xFF9F1239),
          pantsColor: Color(0xFF18181B),
          shoeColor: Color(0xFF27272A),
          hasWhiteSocks: false,
          hasWhiteSole: false,
          skinHighlight: Color(0xFFFDE2CE),
          skinShadow: Color(0xFFC98E6B),
          hairOrHatColor: Color(0xFF7C2D12),
        );
      case CharacterVisualRole.professorVane:
        return const _RolePalette(
          torsoPrimary: Color(0xFF78350F),
          torsoAccent: Color(0xFFFEF3C7),
          collarColor: Color(0xFFF8FAFC),
          sleeveColor: Color(0xFF78350F),
          pantsColor: Color(0xFF334155),
          shoeColor: Color(0xFF451A03),
          hasWhiteSocks: false,
          hasWhiteSole: false,
          skinHighlight: Color(0xFFFCE7D6),
          skinShadow: Color(0xFFC59B7E),
          hairOrHatColor: Color(0xFFE2E8F0),
        );
      case CharacterVisualRole.mateoSilva:
        return const _RolePalette(
          torsoPrimary: Color(0xFF047857),
          torsoAccent: Color(0xFFA3E635),
          collarColor: Color(0xFF064E3B),
          sleeveColor: Color(0xFF065F46),
          pantsColor: Color(0xFF1E293B),
          shoeColor: Color(0xFF0F172A),
          hasWhiteSocks: false,
          hasWhiteSole: true,
          skinHighlight: Color(0xFFE8B48A),
          skinShadow: Color(0xFFB0784E),
          hairOrHatColor: Color(0xFF1C1917),
        );
      case CharacterVisualRole.elenaRostova:
        return const _RolePalette(
          torsoPrimary: Color(0xFFF8FAFC),
          torsoAccent: Color(0xFF06B6D4),
          collarColor: Color(0xFFCBD5E1),
          sleeveColor: Color(0xFFE2E8F0),
          pantsColor: Color(0xFF0F172A),
          shoeColor: Color(0xFF1E293B),
          hasWhiteSocks: false,
          hasWhiteSole: true,
          skinHighlight: Color(0xFFFFE4D2),
          skinShadow: Color(0xFFCFA082),
          hairOrHatColor: Color(0xFFFDE047),
        );
      case CharacterVisualRole.marcusVance:
        return const _RolePalette(
          torsoPrimary: Color(0xFF1E293B),
          torsoAccent: Color(0xFFF59E0B),
          collarColor: Color(0xFFD97706),
          sleeveColor: Color(0xFF334155),
          pantsColor: Color(0xFF0F172A),
          shoeColor: Color(0xFF1C1917),
          hasWhiteSocks: false,
          hasWhiteSole: false,
          skinHighlight: Color(0xFF8D5524),
          skinShadow: Color(0xFF5C3414),
          hairOrHatColor: Color(0xFF090D16),
        );
      case CharacterVisualRole.soraTakahashi:
        return const _RolePalette(
          torsoPrimary: Color(0xFF5B21B6),
          torsoAccent: Color(0xFFEC4899),
          collarColor: Color(0xFF3B0764),
          sleeveColor: Color(0xFF4C1D95),
          pantsColor: Color(0xFF18181B),
          shoeColor: Color(0xFF090D16),
          hasWhiteSocks: false,
          hasWhiteSole: true,
          skinHighlight: Color(0xFFFDE6D2),
          skinShadow: Color(0xFFC89E7C),
          hairOrHatColor: Color(0xFF090D16),
        );
      case CharacterVisualRole.landlord:
        return const _RolePalette(
          torsoPrimary: Color(0xFF7F1D1D),
          torsoAccent: Color(0xFFFBBF24),
          collarColor: Color(0xFFFEF3C7),
          sleeveColor: Color(0xFF991B1B),
          pantsColor: Color(0xFF1C1917),
          shoeColor: Color(0xFF451A03),
          hasWhiteSocks: false,
          hasWhiteSole: false,
          skinHighlight: Color(0xFFF5D0B5),
          skinShadow: Color(0xFFB98463),
          hairOrHatColor: Color(0xFF292524),
        );
      case CharacterVisualRole.securityGuard:
        return const _RolePalette(
          torsoPrimary: Color(0xFF1D4ED8),
          torsoAccent: Color(0xFFFBBF24),
          collarColor: Color(0xFF1E3A8A),
          sleeveColor: Color(0xFF1E40AF),
          pantsColor: Color(0xFF0F172A),
          shoeColor: Color(0xFF090D16),
          hasWhiteSocks: false,
          hasWhiteSole: false,
          skinHighlight: Color(0xFFF6C9A8),
          skinShadow: Color(0xFFB9805C),
          hairOrHatColor: Color(0xFF1E3A8A),
        );
      case CharacterVisualRole.fastAgent:
        return const _RolePalette(
          torsoPrimary: Color(0xFF0F172A),
          torsoAccent: Color(0xFFEF4444),
          collarColor: Color(0xFFEF4444),
          sleeveColor: Color(0xFF1E293B),
          pantsColor: Color(0xFF090D16),
          shoeColor: Color(0xFFEF4444),
          hasWhiteSocks: false,
          hasWhiteSole: true,
          skinHighlight: Color(0xFFF6C9A8),
          skinShadow: Color(0xFFB9805C),
          hairOrHatColor: Color(0xFF991B1B),
        );
      case CharacterVisualRole.heavyGuard:
        return const _RolePalette(
          torsoPrimary: Color(0xFF1E3A8A),
          torsoAccent: Color(0xFF94A3B8),
          collarColor: Color(0xFF64748B),
          sleeveColor: Color(0xFF1E40AF),
          pantsColor: Color(0xFF090D16),
          shoeColor: Color(0xFF090D16),
          hasWhiteSocks: false,
          hasWhiteSole: false,
          skinHighlight: Color(0xFFE0AC86),
          skinShadow: Color(0xFF9E6B49),
          hairOrHatColor: Color(0xFF334155),
        );
      case CharacterVisualRole.guardDog:
      case CharacterVisualRole.securityDrone:
        return const _RolePalette(
          torsoPrimary: Color(0xFF1E293B),
          torsoAccent: Color(0xFFEF4444),
          collarColor: Color(0xFFEF4444),
          sleeveColor: Color(0xFF1E293B),
          pantsColor: Color(0xFF0F172A),
          shoeColor: Color(0xFF090D16),
          hasWhiteSocks: false,
          hasWhiteSole: false,
          skinHighlight: Color(0xFFF6C9A8),
          skinShadow: Color(0xFFB9805C),
          hairOrHatColor: Color(0xFF1E293B),
        );
    }
  }
}

class _RolePalette {
  final Color torsoPrimary;
  final Color torsoAccent;
  final Color collarColor;
  final Color sleeveColor;
  final Color pantsColor;
  final Color shoeColor;
  final bool hasWhiteSocks;
  final bool hasWhiteSole;
  final Color skinHighlight;
  final Color skinShadow;
  final Color hairOrHatColor;

  const _RolePalette({
    required this.torsoPrimary,
    required this.torsoAccent,
    required this.collarColor,
    required this.sleeveColor,
    required this.pantsColor,
    required this.shoeColor,
    required this.hasWhiteSocks,
    required this.hasWhiteSole,
    required this.skinHighlight,
    required this.skinShadow,
    required this.hairOrHatColor,
  });
}
