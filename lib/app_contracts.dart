import 'dart:math' as math;

const String kDefaultLocale = 'en-US';
const int kChapterCount = 60;
const int kLevelsPerChapter = 20;
const int kTotalCampaignLevels = kChapterCount * kLevelsPerChapter; // 1,200

const List<String> kPrioritizedAndReturningCast = [
  'Bob',
  'Nickie Heisst',
  'Professor Vane',
  'Sam',
  'Don Cannelloni',
  'Dr. Thievious',
  'Manny Roswell',
  'Cassie',
];

const List<String> kNewCast = [
  'Kaelen Mercer',
  'Nadia Osei',
  'Mateo Silva',
  'Mei-Ling Zhou',
  'Zara Al-Mansoor',
  'Henrik Lindholm',
];

const List<String> kGadgetCatalog = [
  'noisemaker',
  'lockpick',
  'stealth_aid',
  'donut',
  'energy_drink',
  'teleport_mine',
  'disguise_staff',
  'disguise_guard',
  'disguise_tech',
];

enum NpcAlertState {
  patrol,
  investigate,
  suspicious,
  alertPursuit,
}

enum HeistOutcome {
  inProgress,
  levelComplete,
  caughtByNpc,
  alarmTriggered,
}

class Point2D {
  final double x;
  final double y;

  const Point2D(this.x, this.y);

  double distanceTo(Point2D other) {
    final dx = x - other.x;
    final dy = y - other.y;
    return math.sqrt(dx * dx + dy * dy);
  }
}

class PreMissionSceneLine {
  final String primarySpeaker;
  final String secondarySpeaker;
  final String languageCode;
  final String spokenLine;
  final bool thiefCollegeReference;
  final bool showProfessorDiplomas;
  final List<String> diplomaTitles;

  const PreMissionSceneLine({
    required this.primarySpeaker,
    required this.secondarySpeaker,
    required this.languageCode,
    required this.spokenLine,
    this.thiefCollegeReference = false,
    this.showProfessorDiplomas = false,
    this.diplomaTitles = const [],
  });
}

class LootNode {
  final String id;
  final String label;
  final int value;
  final bool requiredForExtraction;
  final Point2D position;
  final bool inBag;
  final bool extracted;

  const LootNode({
    required this.id,
    required this.label,
    required this.value,
    required this.requiredForExtraction,
    required this.position,
    this.inBag = false,
    this.extracted = false,
  });

  LootNode copyWith({
    bool? inBag,
    bool? extracted,
  }) {
    return LootNode(
      id: id,
      label: label,
      value: value,
      requiredForExtraction: requiredForExtraction,
      position: position,
      inBag: inBag ?? this.inBag,
      extracted: extracted ?? this.extracted,
    );
  }
}

class MaxGuardTelemetry {
  final String id;
  final String archetype;
  final NpcAlertState state;
  final Point2D position;
  final double facingAngle;
  final double alertMeter; // 0.0..=100.0
  final double soundSensitivity;
  final double lightSensitivity;

  const MaxGuardTelemetry({
    required this.id,
    required this.archetype,
    required this.state,
    required this.position,
    required this.facingAngle,
    required this.alertMeter,
    required this.soundSensitivity,
    required this.lightSensitivity,
  });
}

class LevelSnapshot {
  final int chapter;
  final int level;
  final String chapterTheme;
  final String levelTitle;
  final int bagCapacity;
  final int baggedCount;
  final int totalLootValue;
  final Point2D playerPos;
  final Point2D extractionPos;
  final double extractionRadius;
  final bool inExtractionZone;
  final bool alarmActive;
  final HeistOutcome outcome;
  final PreMissionSceneLine preMissionLine;
  final List<String> activeGadgets;
  final Map<String, bool> activeGimmicks;
  final List<LootNode> lootItems;
  final List<MaxGuardTelemetry> guards;

  const LevelSnapshot({
    required this.chapter,
    required this.level,
    required this.chapterTheme,
    required this.levelTitle,
    required this.bagCapacity,
    required this.baggedCount,
    required this.totalLootValue,
    required this.playerPos,
    required this.extractionPos,
    required this.extractionRadius,
    required this.inExtractionZone,
    required this.alarmActive,
    required this.outcome,
    required this.preMissionLine,
    required this.activeGadgets,
    required this.activeGimmicks,
    required this.lootItems,
    required this.guards,
  });

  /// Enforces beatability, 1-1 safe Golden Scepter tutorial rules, and bag >= required loot.
  LevelSnapshot sanitize() {
    final safeChapter = chapter.clamp(1, kChapterCount);
    final safeLevel = level.clamp(1, kLevelsPerChapter);
    final isTutorial = safeChapter == 1 && safeLevel == 1;

    final safeGuards =
        isTutorial ? const <MaxGuardTelemetry>[] : guards.take(8).toList();

    final safeLoot = isTutorial
        ? [
            LootNode(
              id: 'ch1_lv1_golden_scepter',
              label: 'Golden Scepter',
              value: 1500,
              requiredForExtraction: true,
              position: const Point2D(10.0, 10.0),
            ),
          ]
        : (lootItems.isEmpty
            ? [
                LootNode(
                  id: 'ch${safeChapter}_lv${safeLevel}_loot_1',
                  label: '$chapterTheme Vault Loot',
                  value: 1200 + safeChapter * 30,
                  requiredForExtraction: true,
                  position: const Point2D(12.0, 12.0),
                ),
              ]
            : lootItems);

    final minCapacity = safeLoot.length < 1 ? 1 : safeLoot.length;
    final safeCapacity =
        bagCapacity < minCapacity ? minCapacity : bagCapacity.clamp(1, 24);
    final safeBagged = baggedCount.clamp(0, safeCapacity);

    final hasAllRequired = safeLoot
        .where((item) => item.requiredForExtraction)
        .every((item) => item.inBag || item.extracted);

    final computedOutcome = (outcome == HeistOutcome.inProgress &&
            inExtractionZone &&
            hasAllRequired)
        ? HeistOutcome.levelComplete
        : outcome;

    return LevelSnapshot(
      chapter: safeChapter,
      level: safeLevel,
      chapterTheme: chapterTheme,
      levelTitle: levelTitle,
      bagCapacity: safeCapacity,
      baggedCount: safeBagged,
      totalLootValue: totalLootValue,
      playerPos: playerPos,
      extractionPos: extractionPos,
      extractionRadius: extractionRadius < 1.5 ? 2.5 : extractionRadius,
      inExtractionZone: inExtractionZone,
      alarmActive: isTutorial ? false : alarmActive,
      outcome: computedOutcome,
      preMissionLine: preMissionLine,
      activeGadgets: activeGadgets,
      activeGimmicks: activeGimmicks,
      lootItems: safeLoot,
      guards: safeGuards,
    );
  }

  bool get isComplete => outcome == HeistOutcome.levelComplete;
}
