import 'dart:math' as math;
import '../app_contracts.dart';
import 'chapter_catalog.dart';

class CampaignLevelGenerator {
  static const List<String> _vaneDiplomas = [
    'Master of Silent Footsteps',
    'Honors in Lock-Picking & Shadows',
    'Fellow of MAX Stealth & Distraction',
    'Grand Chancellor of Thief College',
  ];

  static PreMissionSceneLine buildBriefing({
    required ChapterBlueprint blueprint,
    required int level,
    required String languageCode,
  }) {
    final ch = blueprint.chapterNumber;
    final theme = blueprint.theme;
    final partner = blueprint.leadScientistOrPartner == 'Bob'
        ? blueprint.secondaryPartner
        : blueprint.leadScientistOrPartner;

    final bool isFirstTutorial = ch == 1 && level == 1;
    final bool isFinale = ch == kChapterCount && level == kLevelsPerChapter;
    final bool showVane = blueprint.hasProfessorVaneDiplomaScene &&
        (isFirstTutorial || isFinale || level == 1 || level == 10 || level == 20);

    final primary = showVane ? 'Bob' : blueprint.leadScientistOrPartner;
    final secondary = showVane ? 'Professor Vane' : partner;

    final bool collegeMention = blueprint.hasThiefCollegeArc &&
        (isFirstTutorial || isFinale || level == 1 || level == 10);

    String line;
    if (isFirstTutorial) {
      line =
          'Bob: "Thief college said start clean—zero guards, one Golden Scepter, straight to extraction." '
          'Professor Vane: "Show me you actually learned something, Bob, while Nickie Heisst watches the perimeter."';
    } else if (isFinale) {
      line =
          'Bob: "Omega Core, level twenty—thief college prep ends right here." '
          'Professor Vane: "Bring back the Final Omega Crown and I might stamp your graduation sheet."';
    } else if (showVane) {
      line =
          'Bob: "I still remember your thief college lectures in $theme, Professor Vane." '
          'Professor Vane: "Check the diplomas first, Bob—MAX guards punish sloppy timing."';
    } else if (collegeMention) {
      line =
          'Bob: "Thief college drills covered rooms like $theme, right $secondary?" '
          '$secondary: "Stay quiet around MAX sound and light sensors, bag the required loot, and hit extraction."';
    } else {
      line =
          '$primary: "Chapter $ch ($theme), Level $level—watch light pools, footsteps, and MAX patrols." '
          '$secondary: "Collect the required loot into your bag and reach extraction without getting caught."';
    }

    return PreMissionSceneLine(
      primarySpeaker: primary,
      secondarySpeaker: secondary,
      languageCode: languageCode.trim().isEmpty ? kDefaultLocale : languageCode.trim(),
      spokenLine: line,
      thiefCollegeReference: collegeMention,
      showProfessorDiplomas: showVane,
      diplomaTitles: showVane ? _vaneDiplomas : const [],
    );
  }

  static LevelSnapshot generateLevel({
    required int chapter,
    required int level,
    String languageCode = kDefaultLocale,
  }) {
    final safeCh = chapter.clamp(1, kChapterCount);
    final safeLv = level.clamp(1, kLevelsPerChapter);
    final blueprint = ChapterCatalog.blueprintFor(safeCh);
    final briefing = buildBriefing(
      blueprint: blueprint,
      level: safeLv,
      languageCode: languageCode,
    );

    if (safeCh == 1 && safeLv == 1) {
      return LevelSnapshot(
        chapter: 1,
        level: 1,
        chapterTheme: blueprint.theme,
        levelTitle: 'Ch.1 ${blueprint.theme} • Lv.1 (Golden Scepter)',
        bagCapacity: 8,
        baggedCount: 0,
        totalLootValue: 0,
        playerPos: const Point2D(2.0, 2.0),
        extractionPos: const Point2D(22.0, 22.0),
        extractionRadius: 2.6,
        inExtractionZone: false,
        alarmActive: false,
        outcome: HeistOutcome.inProgress,
        preMissionLine: briefing,
        activeGadgets: const ['lockpick', 'noisemaker', 'stealth_aid'],
        activeGimmicks: const {
          'doors': true,
          'windows': false,
          'fences': false,
          'conveyors': false,
          'portals': false,
          'cctvs': false,
          'lasers': false,
          'buttons': false,
          'paintFootprints': false,
          'hidingSpots': true,
        },
        lootItems: const [
          LootNode(
            id: 'ch1_lv1_golden_scepter',
            label: 'Golden Scepter',
            value: 1500,
            requiredForExtraction: true,
            position: Point2D(10.0, 10.0),
          ),
        ],
        guards: const [],
      ).sanitize();
    }

    final globalIndex = (safeCh - 1) * kLevelsPerChapter + (safeLv - 1);
    final extraLoot = math.min(11, globalIndex ~/ 95);
    final totalLootCount = math.min(14, 1 + extraLoot);
    final bagCap = math.max(totalLootCount, math.min(16, 8 + (safeCh ~/ 10)));
    final guardCount = math.min(8, 1 + (globalIndex ~/ 55));

    final lootList = <LootNode>[
      for (int i = 0; i < totalLootCount; i++)
        LootNode(
          id: 'ch${safeCh}_lv${safeLv}_item_${i + 1}',
          label: (safeCh == kChapterCount &&
                  safeLv == kLevelsPerChapter &&
                  i == totalLootCount - 1)
              ? 'Final Omega Crown'
              : (i == totalLootCount - 1
                  ? '${blueprint.theme} Master Relic'
                  : '${blueprint.theme} Loot ${i + 1}'),
          value: (i == totalLootCount - 1)
              ? 1800 + safeCh * 45 + safeLv * 20
              : 250 + i * 75 + safeCh * 15,
          requiredForExtraction: i == totalLootCount - 1,
          position: Point2D(
            (4.0 + i * 2.1).clamp(3.0, 26.0),
            (((i * 3 + safeCh + safeLv) % 22) + 3).toDouble(),
          ),
        ),
    ];

    final guardList = <MaxGuardTelemetry>[
      for (int g = 0; g < guardCount; g++)
        MaxGuardTelemetry(
          id: 'ch${safeCh}_lv${safeLv}_guard_${g + 1}',
          archetype: g % 3 == 0
              ? 'MAX_SENTINEL'
              : (g % 3 == 1 ? 'FAST_AGENT' : 'MAX_GUARD'),
          state: NpcAlertState.patrol,
          position: Point2D(
            7.0,
            (5.0 + g * 2.8).clamp(4.0, 24.0),
          ),
          facingAngle: 0.0,
          alertMeter: 0.0,
          soundSensitivity: 2.0,
          lightSensitivity: 2.0,
        ),
    ];

    final gadgetCount = math.min(kGadgetCatalog.length, 3 + (safeCh ~/ 8));
    final levelGadgets = kGadgetCatalog.take(gadgetCount).toList();

    final isFinale = safeCh == kChapterCount && safeLv == kLevelsPerChapter;

    return LevelSnapshot(
      chapter: safeCh,
      level: safeLv,
      chapterTheme: blueprint.theme,
      levelTitle: isFinale
          ? 'Ch.60 ${blueprint.theme} • Lv.20 (Final Omega Crown)'
          : 'Ch.$safeCh ${blueprint.theme} • Lv.$safeLv',
      bagCapacity: bagCap,
      baggedCount: 0,
      totalLootValue: 0,
      playerPos: const Point2D(2.0, 2.0),
      extractionPos: const Point2D(25.0, 25.0),
      extractionRadius: 2.5,
      inExtractionZone: false,
      alarmActive: false,
      outcome: HeistOutcome.inProgress,
      preMissionLine: briefing,
      activeGadgets: levelGadgets,
      activeGimmicks: {
        'doors': true,
        'windows': safeLv >= 2 || safeCh >= 1,
        'fences': safeCh >= 2,
        'conveyors': safeCh >= 3,
        'portals': safeCh >= 4,
        'cctvs': safeCh >= 1,
        'lasers': safeCh >= 2,
        'buttons': safeCh >= 2,
        'paintFootprints': safeCh >= 5,
        'hidingSpots': true,
      },
      lootItems: lootList,
      guards: guardList,
    ).sanitize();
  }

  static List<List<LevelSnapshot>> generateEntireCampaign({
    String languageCode = kDefaultLocale,
  }) {
    return List<List<LevelSnapshot>>.generate(
      kChapterCount,
      (chIdx) => List<LevelSnapshot>.generate(
        kLevelsPerChapter,
        (lvIdx) => generateLevel(
          chapter: chIdx + 1,
          level: lvIdx + 1,
          languageCode: languageCode,
        ),
        growable: false,
      ),
      growable: false,
    );
  }
}
