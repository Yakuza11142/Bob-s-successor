import 'package:flutter/material.dart';
import '../app_contracts.dart';

class FaceToFaceBriefingStage extends StatelessWidget {
  final LevelSnapshot snapshot;
  final VoidCallback onStartMission;
  final VoidCallback onReplayVoice;

  const FaceToFaceBriefingStage({
    super.key,
    required this.snapshot,
    required this.onStartMission,
    required this.onReplayVoice,
  });

  @override
  Widget build(BuildContext context) {
    final safe = snapshot.sanitize();
    final line = safe.preMissionLine;

    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 76),
          child: Card(
            color: const Color(0xFF0D1321).withValues(alpha: 0.90),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: Color(0xFFFFD166), width: 1.2),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${line.primarySpeaker}  ↔  ${line.secondarySpeaker}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Color(0xFFFFD166),
                          ),
                        ),
                      ),
                      Chip(
                        label: Text(line.languageCode),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    line.spokenLine,
                    style: const TextStyle(fontSize: 14, height: 1.35),
                  ),
                  if (line.showProfessorDiplomas &&
                      line.diplomaTitles.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1D2D44),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFFD166)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Professor Vane — Thief College Diplomas',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFFFD166),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          for (final diploma in line.diplomaTitles)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                '• $diploma',
                                style: const TextStyle(fontSize: 12.5),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton.icon(
                        onPressed: onReplayVoice,
                        icon: const Icon(Icons.volume_up),
                        label: const Text('Speak'),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        onPressed: onStartMission,
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Begin Heist'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
