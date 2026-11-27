import 'dart:convert';
import '../app_contracts.dart';
import '../campaign/chapter_catalog.dart';

class CustomLevelBuilder {
  final List<LevelSnapshot> _customLevels = [];

  List<LevelSnapshot> get levels => List<LevelSnapshot>.unmodifiable(_customLevels);

  LevelSnapshot createAndSanitizeCustomLevel({
    required String id,
    required String title,
    int chapter = 1,
    int level = 1,
    String theme = 'Suburbs',
    int bagCapacity = 8,
    int guardCount = 1,
    int lootCount = 2,
    Point2D extractionPos = const Point2D(24.0, 24.0),
    String languageCode = kDefaultLocale,
    String leadPartner = 'Nickie Heisst',
    bool includeProfessorVane = false,
  }) {
    final safeCh = chapter.clamp(1, kChapterCount);
    final safeLv = level.clamp(1, kLevelsPerChapter);
    final safeTheme = theme.trim().isEmpty
        ? ChapterCatalog.blueprintFor(safeCh).theme
        : theme.trim();
    final safePartner = leadPartner.trim().isEmpty ? 'Nickie Heisst' : leadPartner.trim();
    final safeLang = languageCode.trim().isEmpty ? kDefaultLocale : languageCode.trim();

    final isZeroGuardTutorial = safeCh == 1 && safeLv == 1 && guardCount == 0;
    final effectiveLootCount =
        isZeroGuardTutorial ? 1 : lootCount.clamp(1, 14);
    final effectiveBagCap = bagCapacity.clamp(effectiveLootCount, 20);

    final loot = <LootNode>[
      for (int i = 0; i < effectiveLootCount; i++)
        LootNode(
          id: '${id}_loot_$i',
          label: isZeroGuardTutorial
              ? 'Golden Scepter'
              : (i == effectiveLootCount - 1
                  ? '$safeTheme Vault Core'
                  : '$safeTheme Cache ${i + 1}'),
          value: 1000 + i * 250,
          requiredForExtraction: i == effectiveLootCount - 1,
          position: Point2D(
            (6.0 + i * 2.5).clamp(2.0, 26.0),
            (6.0 + i * 2.0).clamp(2.0, 26.0),
          ),
        ),
    ];

    final guards = isZeroGuardTutorial
        ? const <MaxGuardTelemetry>[]
        : [
            for (int g = 0; g < guardCount.clamp(1, 8); g++)
              MaxGuardTelemetry(
                id: '${id}_guard_$g',
                archetype: g % 2 == 0 ? 'MAX_GUARD' : 'MAX_SENTINEL',
                state: NpcAlertState.patrol,
                position: Point2D(10.0, (7.0 + g * 2.5).clamp(3.0, 25.0)),
                facingAngle: 0.0,
                alertMeter: 0.0,
                soundSensitivity: 2.0,
                lightSensitivity: 2.0,
              ),
          ];

    final spoken = includeProfessorVane
        ? 'Bob: "Custom thief college test—let us see if we pass." Professor Vane: "Check my diplomas before you bag the loot."'
        : 'Bob: "Custom run with $safePartner—stay quiet around MAX guards and hit extraction."';

    final draft = LevelSnapshot(
      chapter: safeCh,
      level: safeLv,
      chapterTheme: safeTheme,
      levelTitle: title.trim().isEmpty ? 'Custom Heist ($id)' : title.trim(),
      bagCapacity: effectiveBagCap,
      baggedCount: 0,
      totalLootValue: 0,
      playerPos: const Point2D(2.0, 2.0),
      extractionPos: Point2D(
        extractionPos.x.clamp(1.0, 28.5),
        extractionPos.y.clamp(1.0, 28.5),
      ),
      extractionRadius: 2.5,
      inExtractionZone: false,
      alarmActive: false,
      outcome: HeistOutcome.inProgress,
      preMissionLine: PreMissionSceneLine(
        primarySpeaker: 'Bob',
        secondarySpeaker: includeProfessorVane ? 'Professor Vane' : safePartner,
        languageCode: safeLang,
        spokenLine: spoken,
        thiefCollegeReference: includeProfessorVane,
        showProfessorDiplomas: includeProfessorVane,
        diplomaTitles: includeProfessorVane
            ? const ['Master of Custom Heists', 'Honors in MAX Stealth']
            : const [],
      ),
      activeGadgets: kGadgetCatalog.take(5).toList(),
      activeGimmicks: const {
        'doors': true,
        'windows': true,
        'fences': true,
        'conveyors': false,
        'portals': true,
        'cctvs': true,
        'lasers': false,
        'buttons': true,
        'paintFootprints': false,
        'hidingSpots': true,
      },
      lootItems: loot,
      guards: guards,
    ).sanitize();

    _customLevels.removeWhere((item) => item.levelTitle == draft.levelTitle);
    _customLevels.add(draft);
    return draft;
  }

  String exportJson() {
    final payload = _customLevels
        .map((snap) => {
              'chapter': snap.chapter,
              'level': snap.level,
              'chapterTheme': snap.chapterTheme,
              'levelTitle': snap.levelTitle,
              'bagCapacity': snap.bagCapacity,
              'extractionPos': {
                'x': snap.extractionPos.x,
                'y': snap.extractionPos.y,
              },
              'extractionRadius': snap.extractionRadius,
              'languageCode': snap.preMissionLine.languageCode,
              'primarySpeaker': snap.preMissionLine.primarySpeaker,
              'secondarySpeaker': snap.preMissionLine.secondarySpeaker,
              'spokenLine': snap.preMissionLine.spokenLine,
              'showProfessorDiplomas': snap.preMissionLine.showProfessorDiplomas,
              'diplomaTitles': snap.preMissionLine.diplomaTitles,
              'activeGadgets': snap.activeGadgets,
              'activeGimmicks': snap.activeGimmicks,
              'lootCount': snap.lootItems.length,
              'guardCount': snap.guards.length,
            })
        .toList();
    return jsonEncode(payload);
  }

  int importJson(String rawJson) {
    _customLevels.clear();
    if (rawJson.trim().isEmpty) return 0;
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! List) return 0;
      int count = 0;
      for (final entry in decoded) {
        if (entry is! Map<String, dynamic>) continue;
        final ext = (entry['extractionPos'] as Map<String, dynamic>?) ?? const {};
        final snap = createAndSanitizeCustomLevel(
          id: 'imp_$count',
          title: (entry['levelTitle'] as String?) ?? 'Imported Level ${count + 1}',
          chapter: (entry['chapter'] as int?) ?? 1,
          level: (entry['level'] as int?) ?? 1,
          theme: (entry['chapterTheme'] as String?) ?? 'Suburbs',
          bagCapacity: (entry['bagCapacity'] as int?) ?? 8,
          guardCount: (entry['guardCount'] as int?) ?? 1,
          lootCount: (entry['lootCount'] as int?) ?? 2,
          extractionPos: Point2D(
            ((ext['x'] as num?)?.toDouble() ?? 24.0),
            ((ext['y'] as num?)?.toDouble() ?? 24.0),
          ),
          languageCode: (entry['languageCode'] as String?) ?? kDefaultLocale,
          leadPartner: (entry['secondarySpeaker'] as String?) ?? 'Nickie Heisst',
          includeProfessorVane:
              (entry['showProfessorDiplomas'] as bool?) ?? false,
        );
        if (snap.bagCapacity >= snap.lootItems.length) {
          count++;
        }
      }
      return count;
    } catch (_) {
      return 0;
    }
  }
}
