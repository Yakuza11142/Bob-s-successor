import 'app_contracts.dart';

/// Pure-code bridge representing the native Rust/C++20 simulation ABI
/// (heist_init_level, heist_step, heist_bag_nearby_loot, heist_use_gadget).
abstract class NativeCoreBridge {
  int totalLevelsCount();
  HeistOutcome initLevel(int chapter, int level);
  HeistOutcome step({
    required double moveX,
    required double moveY,
    required double dt,
  });
  int bagNearbyLoot(double pickupRadius);
  bool useGadget(int gadgetId);
}

class PureDartFallbackNativeBridge implements NativeCoreBridge {
  int _chapter = 1;
  int _level = 1;
  HeistOutcome _outcome = HeistOutcome.inProgress;

  @override
  int totalLevelsCount() => kTotalCampaignLevels; // 1,200

  @override
  HeistOutcome initLevel(int chapter, int level) {
    _chapter = chapter.clamp(1, kChapterCount);
    _level = level.clamp(1, kLevelsPerChapter);
    _outcome = HeistOutcome.inProgress;
    return _outcome;
  }

  @override
  HeistOutcome step({
    required double moveX,
    required double moveY,
    required double dt,
  }) {
    return _outcome;
  }

  @override
  int bagNearbyLoot(double pickupRadius) => 0;

  @override
  bool useGadget(int gadgetId) => gadgetId >= 0 && gadgetId < kGadgetCatalog.length;

  int get currentChapter => _chapter;
  int get currentLevel => _level;
}
