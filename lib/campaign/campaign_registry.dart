import '../app_contracts.dart';
import 'chapter_catalog.dart';
import 'level_generator.dart';

class CampaignRegistry {
  static final List<List<LevelSnapshot>> _allLevels =
      CampaignLevelGenerator.generateEntireCampaign(languageCode: kDefaultLocale);

  static int get totalChapters => _allLevels.length; // 60
  static int get levelsPerChapter => kLevelsPerChapter; // 20
  static int get totalLevels => totalChapters * levelsPerChapter; // 1,200

  static LevelSnapshot getLevel({
    required int chapter,
    required int level,
    String languageCode = kDefaultLocale,
  }) {
    final safeCh = chapter.clamp(1, totalChapters);
    final safeLv = level.clamp(1, levelsPerChapter);
    final base = _allLevels[safeCh - 1][safeLv - 1];

    final cleanLang =
        languageCode.trim().isEmpty ? kDefaultLocale : languageCode.trim();
    if (base.preMissionLine.languageCode == cleanLang) {
      return base.sanitize();
    }

    final updatedBriefing = PreMissionSceneLine(
      primarySpeaker: base.preMissionLine.primarySpeaker,
      secondarySpeaker: base.preMissionLine.secondarySpeaker,
      languageCode: cleanLang,
      spokenLine: base.preMissionLine.spokenLine,
      thiefCollegeReference: base.preMissionLine.thiefCollegeReference,
      showProfessorDiplomas: base.preMissionLine.showProfessorDiplomas,
      diplomaTitles: base.preMissionLine.diplomaTitles,
    );

    return LevelSnapshot(
      chapter: base.chapter,
      level: base.level,
      chapterTheme: base.chapterTheme,
      levelTitle: base.levelTitle,
      bagCapacity: base.bagCapacity,
      baggedCount: base.baggedCount,
      totalLootValue: base.totalLootValue,
      playerPos: base.playerPos,
      extractionPos: base.extractionPos,
      extractionRadius: base.extractionRadius,
      inExtractionZone: base.inExtractionZone,
      alarmActive: base.alarmActive,
      outcome: base.outcome,
      preMissionLine: updatedBriefing,
      activeGadgets: base.activeGadgets,
      activeGimmicks: base.activeGimmicks,
      lootItems: base.lootItems,
      guards: base.guards,
    ).sanitize();
  }

  static List<ChapterBlueprint> chapters() => ChapterCatalog.allChapters;
}
