import 'package:flutter/material.dart';
import '../app_contracts.dart';
import '../campaign/chapter_catalog.dart';

class FaceToFaceBriefingStage extends StatelessWidget {
  final LevelSnapshot snapshot;
  final VoidCallback onReplayVoice;
  final VoidCallback onStartMission;

  const FaceToFaceBriefingStage({
    super.key,
    required this.snapshot,
    required this.onReplayVoice,
    required this.onStartMission,
  });

  @override
  Widget build(BuildContext context) {
    final safe = snapshot.sanitize();
    final chapterBp = ChapterCatalog.forChapter(safe.chapter);

    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 72),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF14110F).withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFD4AF37), width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Bob  ↔  ${chapterBp.leadScientistOrPartner}',
                      style: const TextStyle(
                        color: Color(0xFFFBBF24),
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF27272A),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      kDefaultLocale,
                      style: TextStyle(
                        color: Color(0xFFE4E4E7),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Chapter ${safe.chapter} (${chapterBp.theme}), Level ${safe.level} — '
                'watch light pools, footsteps, and guard patrols.\n'
                '${chapterBp.leadScientistOrPartner}: "Collect the required loot into '
                'your bag and reach extraction without getting caught."',
                maxLines: 6,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFD4AF37)),
                    ),
                    onPressed: onReplayVoice,
                    icon: const Icon(Icons.volume_up, size: 17),
                    label: const Text('Speak'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFEAB308),
                        foregroundColor: const Color(0xFF111827),
                      ),
                      onPressed: onStartMission,
                      icon: const Icon(Icons.play_arrow, size: 18),
                      label: const Text(
                        'Begin Heist',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
