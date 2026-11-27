// lib/ui/heist_hud.dart
import 'package:flutter/material.dart';
import '../app_contracts.dart';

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
    return SafeArea(
      child: Stack(
        children: [
          Positioned(
            top: 10,
            left: 12,
            right: 12,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Chip(
                  label: Text(
                    'Bag ${safe.baggedCount}/${safe.bagCapacity} • \$${safe.totalLootValue}',
                  ),
                ),
                Chip(
                  label: Text(
                    safe.inExtractionZone ? 'EXTRACT READY' : 'FIND LOOT & EXIT',
                  ),
                ),
                IconButton(
                  tooltip: 'Chapters (1-60)',
                  onPressed: onOpenChapters,
                  icon: const Icon(Icons.grid_view),
                ),
                IconButton(
                  tooltip: 'Custom Level Editor',
                  onPressed: onOpenEditor,
                  icon: const Icon(Icons.edit_road),
                ),
                IconButton(
                  tooltip: 'Settings',
                  onPressed: onOpenSettings,
                  icon: const Icon(Icons.settings),
                ),
                IconButton(
                  tooltip: 'Retry Level',
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
          if (showSubtitles && safe.preMissionLine.spokenLine.isNotEmpty)
            Positioned(
              bottom: 72,
              left: 16,
              right: 16,
              child: Card(
                color: Colors.black.withValues(alpha: 0.78),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        safe.preMissionLine.spokenLine,
                        style: const TextStyle(fontSize: 13),
                      ),
                      if (safe.preMissionLine.showProfessorDiplomas &&
                          safe.preMissionLine.diplomaTitles.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            'Diplomas: ${safe.preMissionLine.diplomaTitles.join(" • ")}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFFFD166),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          Positioned(
            bottom: 16,
            right: 16,
            child: FloatingActionButton.extended(
              onPressed: onUseGadget,
              icon: const Icon(Icons.bolt),
              label: Text(
                safe.activeGadgets.isEmpty
                    ? 'Gadget'
                    : safe.activeGadgets.first.toUpperCase(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
