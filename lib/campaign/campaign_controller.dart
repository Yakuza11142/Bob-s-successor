import 'dart:math' as math;
import '../app_contracts.dart';
import 'level_generator.dart';

class CampaignController {
  int _chapter;
  int _level;
  String _languageCode;
  int _highestUnlockedChapter;
  int _highestUnlockedLevel;
  late LevelSnapshot _current;

  CampaignController({
    int initialChapter = 1,
    int initialLevel = 1,
    String languageCode = kDefaultLocale,
    int highestUnlockedChapter = 1,
    int highestUnlockedLevel = 1,
  })  : _chapter = initialChapter.clamp(1, kChapterCount),
        _level = initialLevel.clamp(1, kLevelsPerChapter),
        _languageCode =
            languageCode.trim().isEmpty ? kDefaultLocale : languageCode.trim(),
        _highestUnlockedChapter = highestUnlockedChapter.clamp(1, kChapterCount),
        _highestUnlockedLevel =
            highestUnlockedLevel.clamp(1, kLevelsPerChapter) {
    _current = CampaignLevelGenerator.generateLevel(
      chapter: _chapter,
      level: _level,
      languageCode: _languageCode,
    );
  }

  LevelSnapshot get currentLevel => _current;
  int get currentChapter => _chapter;
  int get currentLevelNumber => _level;

  bool isUnlocked(int chapter, int level) {
    final targetIndex = (chapter - 1) * kLevelsPerChapter + (level - 1);
    final unlockedIndex =
        (_highestUnlockedChapter - 1) * kLevelsPerChapter +
            (_highestUnlockedLevel - 1);
    return targetIndex <= unlockedIndex;
  }

  void selectLevel(int chapter, int level, {bool forceUnlock = false}) {
    final safeCh = chapter.clamp(1, kChapterCount);
    final safeLv = level.clamp(1, kLevelsPerChapter);
    if (!forceUnlock && !isUnlocked(safeCh, safeLv)) {
      return;
    }
    _chapter = safeCh;
    _level = safeLv;
    _current = CampaignLevelGenerator.generateLevel(
      chapter: _chapter,
      level: _level,
      languageCode: _languageCode,
    );
  }

  void retryCurrentLevel() {
    _current = CampaignLevelGenerator.generateLevel(
      chapter: _chapter,
      level: _level,
      languageCode: _languageCode,
    );
  }

  void setLanguage(String newLanguageCode) {
    _languageCode =
        newLanguageCode.trim().isEmpty ? kDefaultLocale : newLanguageCode.trim();
    _current = CampaignLevelGenerator.generateLevel(
      chapter: _chapter,
      level: _level,
      languageCode: _languageCode,
    );
  }

  void stepSimulation({
    required double moveX,
    required double moveY,
    required double dt,
    double speed = 6.2,
    double pickupRadius = 2.0,
  }) {
    if (_current.outcome != HeistOutcome.inProgress) return;
    final safeDt = dt.isFinite ? dt.clamp(0.0, 0.1) : 0.0;
    if (safeDt <= 0.0) return;

    final mx = moveX.isFinite ? moveX.clamp(-1.0, 1.0) : 0.0;
    final my = moveY.isFinite ? moveY.clamp(-1.0, 1.0) : 0.0;
    final mag = math.sqrt(mx * mx + my * my);

    var nextPos = _current.playerPos;
    if (mag > 0.001) {
      final nx = mx / mag;
      final ny = my / mag;
      nextPos = Point2D(
        (nextPos.x + nx * speed * safeDt).clamp(0.5, 29.5),
        (nextPos.y + ny * speed * safeDt).clamp(0.5, 29.5),
      );
    }

    var baggedCount = _current.baggedCount;
    var lootValue = _current.totalLootValue;
    final updatedLoot = <LootNode>[];

    for (final item in _current.lootItems) {
      if (!item.inBag &&
          !item.extracted &&
          baggedCount < _current.bagCapacity &&
          nextPos.distanceTo(item.position) <= pickupRadius) {
        baggedCount++;
        lootValue += item.value;
        updatedLoot.add(item.copyWith(inBag: true));
      } else {
        updatedLoot.add(item);
      }
    }

    final inExtract =
        nextPos.distanceTo(_current.extractionPos) <= _current.extractionRadius;
    final hasAllRequired = updatedLoot
        .where((item) => item.requiredForExtraction)
        .every((item) => item.inBag || item.extracted);

    var nextOutcome = _current.outcome;
    final finalizedLoot = <LootNode>[];
    if (inExtract && hasAllRequired) {
      nextOutcome = HeistOutcome.levelComplete;
      baggedCount = 0;
      for (final item in updatedLoot) {
        finalizedLoot.add(
          item.inBag ? item.copyWith(inBag: false, extracted: true) : item,
        );
      }
      _unlockNextLevel();
    } else {
      finalizedLoot.addAll(updatedLoot);
    }

    _current = LevelSnapshot(
      chapter: _current.chapter,
      level: _current.level,
      chapterTheme: _current.chapterTheme,
      levelTitle: _current.levelTitle,
      bagCapacity: _current.bagCapacity,
      baggedCount: baggedCount,
      totalLootValue: lootValue,
      playerPos: nextPos,
      extractionPos: _current.extractionPos,
      extractionRadius: _current.extractionRadius,
      inExtractionZone: inExtract,
      alarmActive: _current.alarmActive,
      outcome: nextOutcome,
      preMissionLine: _current.preMissionLine,
      activeGadgets: _current.activeGadgets,
      activeGimmicks: _current.activeGimmicks,
      lootItems: finalizedLoot,
      guards: _current.guards,
    ).sanitize();
  }

  void _unlockNextLevel() {
    if (_level < kLevelsPerChapter) {
      final nextLv = _level + 1;
      final currentMax = (_highestUnlockedChapter - 1) * kLevelsPerChapter +
          (_highestUnlockedLevel - 1);
      final candidateMax = (_chapter - 1) * kLevelsPerChapter + (nextLv - 1);
      if (candidateMax > currentMax) {
        _highestUnlockedChapter = _chapter;
        _highestUnlockedLevel = nextLv;
      }
    } else if (_chapter < kChapterCount) {
      final nextCh = _chapter + 1;
      final currentMax = (_highestUnlockedChapter - 1) * kLevelsPerChapter +
          (_highestUnlockedLevel - 1);
      final candidateMax = (nextCh - 1) * kLevelsPerChapter;
      if (candidateMax > currentMax) {
        _highestUnlockedChapter = nextCh;
        _highestUnlockedLevel = 1;
      }
    }
  }

  bool advanceToNextLevel() {
    if (!_current.isComplete) return false;
    if (_level < kLevelsPerChapter) {
      selectLevel(_chapter, _level + 1, forceUnlock: true);
      return true;
    }
    if (_chapter < kChapterCount) {
      selectLevel(_chapter + 1, 1, forceUnlock: true);
      return true;
    }
    return false;
  }
}
