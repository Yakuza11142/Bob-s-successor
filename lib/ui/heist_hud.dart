import 'package:flutter/material.dart';
import '../app_contracts.dart';
import '../campaign/chapter_catalog.dart';

class HeistHudOverlay extends StatelessWidget {
  final LevelSnapshot snapshot;
  final bool showSubtitles;
  final VoidCallback onRetry;
  final VoidCallback onOpenChapters;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenEditor;
  final VoidCallback onUseGadget;

  const HeistHudOverlay({
    super.key,
    required this.snapshot,
    required this.showSubtitles,
    required this.onRetry,
    required this.onOpenChapters,
    required this.onOpenSettings,
    required this.onOpenEditor,
    required this.onUseGadget,
  });

  @override
  Widget build(BuildContext context) {
    final safe = snapshot.sanitize();
    final chapterBp = ChapterCatalog.forChapter(safe.chapter);
    final alertColor = switch (safe.alertLevel) {
      AlertLevel.pursuit => const Color(0xFFEF4444),
      AlertLevel.suspicious => const Color(0xFFF59E0B),
      AlertLevel.investigating => const Color(0xFFFACC15),
      AlertLevel.patrol => const Color(0xFF10B981),
    };

    return SafeArea(
      child: Stack(
        children: [
          Positioned(
            top: 10,
            left: 12,
            right: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E1B18).withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFD4AF37),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.shopping_bag,
                            size: 16,
                            color: Color(0xFFFBBF24),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Bag ${safe.baggedCount}/${safe.bagCapacity} • \$${safe.totalLootValue}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: onOpenChapters,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: chapterBp.accentColor,
                            width: 1.3,
                          ),
                        ),
                        child: Text(
                          'CH ${safe.chapter}/60 • LV ${safe.level}/20',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E1B18).withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: alertColor, width: 1.3),
                        ),
                        child: Text(
                          safe.objectiveText.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: alertColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _MiniHudButton(
                      icon: Icons.build_circle_outlined,
                      onTap: onOpenEditor,
                    ),
                    const SizedBox(width: 8),
                    _MiniHudButton(
                      icon: Icons.menu_book_rounded,
                      onTap: onOpenChapters,
                    ),
                    const SizedBox(width: 8),
                    _MiniHudButton(
                      icon: Icons.settings,
                      onTap: onOpenSettings,
                    ),
                    const SizedBox(width: 8),
                    _MiniHudButton(
                      icon: Icons.refresh,
                      onTap: onRetry,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        chapterBp.theme,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          shadows: const [
                            Shadow(color: Colors.black, blurRadius: 4),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 18,
            right: 16,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB45309),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: onUseGadget,
              icon: const Icon(Icons.bolt, size: 18, color: Color(0xFFFDE047)),
              label: Text(
                safe.primaryGadgetLabel.toUpperCase(),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniHudButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MiniHudButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A).withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: Icon(icon, size: 18, color: const Color(0xFFE2E8F0)),
      ),
    );
  }
}
