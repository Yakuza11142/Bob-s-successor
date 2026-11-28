import 'dart:math' as math;
import 'package:flutter/material.dart';

enum CharacterVisualRole {
  bob,
  nickieHeisst,
  professorVane,
  scientistPartner,
  securityGuard,
  fastAgent,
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
    if (key.contains('fast') || key.contains('agent')) {
      return CharacterVisualRole.fastAgent;
    }
    if (key.contains('guard') ||
        key.contains('sentinel') ||
        key.contains('max') ||
        key.contains('enemy')) {
      return CharacterVisualRole.securityGuard;
    }
    return CharacterVisualRole.scientistPartner;
  }

  static void paintCharacter3D({
    required Canvas canvas,
    required Offset baseCenter,
    required double scale,
    required CharacterVisualRole role,
    bool facingRight = true,
    double walkPhase = 0.0,
    bool showNameTag = false,
    String nameTagText = '',
    double alertRatio = 0.0,
  }) {
    final dir = facingRight ? 1.0 : -1.0;
    final stride = math.sin(walkPhase) * 4.2 * scale;
    final palette = _paletteFor(role);

    // 1. Grey 3D Circular Stand Disc + Grounded Shadow
    final standRect = Rect.fromCenter(
      center: Offset(baseCenter.dx, baseCenter.dy + 3.5 * scale),
      width: 56.0 * scale,
      height: 15.0 * scale,
    );
    canvas.drawOval(
      standRect.shift(Offset(0, 3.5 * scale)),
      Paint()..color = Colors.black.withValues(alpha: 0.42),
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

    // 2. Articulated 3D Legs (Hip -> Knee -> Ankle -> Sock & Sneaker)
    void drawLeg({required double xOffset, required double swing}) {
      final hip = Offset(baseCenter.dx + xOffset * scale, baseCenter.dy - 38.0 * scale);
      final knee = Offset(
        baseCenter.dx + (xOffset + dir * 1.2) * scale + swing * 0.55 * dir,
        baseCenter.dy - 21.0 * scale,
      );
      final ankle = Offset(
        baseCenter.dx + xOffset * scale + swing * dir,
        baseCenter.dy - 5.5 * scale,
      );

      // Upper & lower trouser segment
      canvas.drawLine(
        hip,
        knee,
        Paint()
          ..color = palette.pantsColor
          ..strokeWidth = 9.0 * scale
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        knee,
        ankle,
        Paint()
          ..color = palette.pantsColor.withValues(alpha: 0.92)
          ..strokeWidth = 7.8 * scale
          ..strokeCap = StrokeCap.round,
      );

      // White sock / ankle cuff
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

      // 3D Sneaker / Shoe
      final shoeRect = Rect.fromCenter(
        center: Offset(ankle.dx + dir * 4.2 * scale, ankle.dy + 2.2 * scale),
        width: 15.5 * scale,
        height: 6.5 * scale,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(shoeRect, Radius.circular(3.2 * scale)),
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

    drawLeg(xOffset: -5.8, swing: -stride);
    drawLeg(xOffset: 5.8, swing: stride);

    // 3. 3D Shaded Torso (Striped Sweater for Bob, Tailored Outfits for Roles)
    final torsoRect = Rect.fromCenter(
      center: Offset(baseCenter.dx, baseCenter.dy - 52.0 * scale),
      width: 26.5 * scale,
      height: 28.5 * scale,
    );
    final torsoRRect = RRect.fromRectAndRadius(
      torsoRect,
      Radius.circular(9.0 * scale),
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
          role == CharacterVisualRole.scientistPartner) {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(baseCenter.dx + dir * 2.0 * scale, torsoRect.center.dy),
            width: 8.0 * scale,
            height: torsoRect.height,
          ),
          Paint()..color = palette.torsoAccent,
        );
      } else if (role == CharacterVisualRole.securityGuard ||
          role == CharacterVisualRole.fastAgent) {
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
          Offset(baseCenter.dx + dir * 5.2 * scale, torsoRect.top + 8.5 * scale),
          2.6 * scale,
          Paint()..color = const Color(0xFFFBBF24),
        );
      }
    }

    // 3D studio highlight & cylindrical shading
    canvas.drawRect(
      torsoRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.22),
            Colors.transparent,
            Colors.black.withValues(alpha: 0.34),
          ],
        ).createShader(torsoRect),
    );
    canvas.restore();

    // Collar
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(baseCenter.dx, torsoRect.top + 1.0 * scale),
          width: 14.5 * scale,
          height: 6.2 * scale,
        ),
        Radius.circular(3.2 * scale),
      ),
      Paint()..color = palette.collarColor,
    );

    // 4. 3D Arms, Hands & Role Props
    final armX = baseCenter.dx + dir * 14.0 * scale;
    final armTopY = baseCenter.dy - 61.0 * scale;
    final armBotY = baseCenter.dy - 42.5 * scale;
    canvas.drawLine(
      Offset(armX, armTopY),
      Offset(armX, armBotY),
      Paint()
        ..color = palette.sleeveColor
        ..strokeWidth = 7.6 * scale
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(armX, armBotY + 2.2 * scale),
      4.3 * scale,
      Paint()..color = palette.skinHighlight,
    );

    if (role == CharacterVisualRole.professorVane) {
      final scrollRect = Rect.fromCenter(
        center: Offset(armX + dir * 4.5 * scale, armBotY + 2.0 * scale),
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
    }

    // 5. Sculpted 3D Head, Mask/Glasses, Hair & Beanie/Cap
    final headCenter = Offset(baseCenter.dx, baseCenter.dy - 79.0 * scale);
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

    // Ear
    canvas.drawCircle(
      Offset(headCenter.dx - dir * 11.8 * scale, headCenter.dy + 1.0 * scale),
      3.5 * scale,
      Paint()..color = palette.skinShadow,
    );

    if (role == CharacterVisualRole.bob) {
      // Eye mask
      final maskRect = Rect.fromCenter(
        center: Offset(headCenter.dx + dir * 1.5 * scale, headCenter.dy + 1.2 * scale),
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
      // Warm orange brow/hair highlight
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(headCenter.dx + dir * 1.0 * scale, headCenter.dy - 4.0 * scale),
            width: 16.5 * scale,
            height: 3.5 * scale,
          ),
          Radius.circular(2.0 * scale),
        ),
        Paint()..color = const Color(0xFFEA580C),
      );
    } else {
      canvas.drawCircle(
        Offset(headCenter.dx + dir * 5.2 * scale, headCenter.dy + 0.6 * scale),
        2.0 * scale,
        Paint()..color = const Color(0xFF111827),
      );
      if (role == CharacterVisualRole.professorVane ||
          role == CharacterVisualRole.nickieHeisst) {
        canvas.drawCircle(
          Offset(headCenter.dx + dir * 5.2 * scale, headCenter.dy + 0.6 * scale),
          4.3 * scale,
          Paint()
            ..color = role == CharacterVisualRole.professorVane
                ? const Color(0xFFD4AF37)
                : const Color(0xFF38BDF8)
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
        role == CharacterVisualRole.fastAgent) {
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
            center: Offset(headCenter.dx + dir * 7.8 * scale, headCenter.dy - 5.6 * scale),
            width: 15.5 * scale,
            height: 3.8 * scale,
          ),
          Radius.circular(2.0 * scale),
        ),
        Paint()..color = const Color(0xFF090D16),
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
          baseCenter.dx - tp.width * 0.5,
          headCenter.dy - headRadius - 14.0 * scale - tp.height,
        ),
      );
    }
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
          torsoAccent: Color(0xFFFDA4AF),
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
      case CharacterVisualRole.scientistPartner:
        return const _RolePalette(
          torsoPrimary: Color(0xFFF1F5F9),
          torsoAccent: Color(0xFF0284C7),
          collarColor: Color(0xFFE2E8F0),
          sleeveColor: Color(0xFFE2E8F0),
          pantsColor: Color(0xFF1E293B),
          shoeColor: Color(0xFF0F172A),
          hasWhiteSocks: false,
          hasWhiteSole: true,
          skinHighlight: Color(0xFFFAD7BD),
          skinShadow: Color(0xFFC28B68),
          hairOrHatColor: Color(0xFF1E1B4B),
        );
      case CharacterVisualRole.securityGuard:
        return const _RolePalette(
          torsoPrimary: Color(0xFF1D4ED8),
          torsoAccent: Color(0xFF93C5FD),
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
