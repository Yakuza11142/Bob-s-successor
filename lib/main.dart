import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'app_contracts.dart';
import 'audio_voice/offline_voice_cue_engine.dart';
import 'campaign/campaign_controller.dart';
import 'editor/custom_level_builder.dart';
import 'scene_3d/camera_rig.dart';
import 'scene_3d/scene_renderer.dart';
import 'settings/settings_store.dart';
import 'ui/heist_hud.dart';
import 'ui/heist_screens.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const StealthHeistApp());
}

class StealthHeistApp extends StatelessWidget {
  const StealthHeistApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stealth Heist • 60 Chapters',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD4AF37),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const HeistLiveGameScreen(),
    );
  }
}

class HeistLiveGameScreen extends StatefulWidget {
  const HeistLiveGameScreen({super.key});

  @override
  State<HeistLiveGameScreen> createState() => _HeistLiveGameScreenState();
}

class _HeistLiveGameScreenState extends State<HeistLiveGameScreen>
    with SingleTickerProviderStateMixin {
  final OfflineSettingsStore _settingsStore = OfflineSettingsStore();
  final OfflineVoiceCueEngine _voiceEngine = OfflineVoiceCueEngine();
  final SmoothChapterPreviewRig _cameraRig =
      SmoothChapterPreviewRig(smoothEnabled: true);
  final CustomLevelBuilder _editorBuilder = CustomLevelBuilder();

  late CampaignController _campaign;
  GameSettingsData _settings = const GameSettingsData();
  Ticker? _ticker;
  Duration? _lastTick;

  double _moveX = 0.0;
  double _moveY = 0.0;
  bool _previewMode = true;
  bool _faceToFaceMode = true;

  @override
  void initState() {
    super.initState();
    _campaign = CampaignController(
      initialChapter: 1,
      initialLevel: 1,
      languageCode: kDefaultLocale,
    );
    _bootOfflineState();
    _ticker = createTicker(_onTick)..start();
  }

  Future<void> _bootOfflineState() async {
    final loadedSettings = await _settingsStore.loadSettings();
    final loadedProgress = await _settingsStore.loadProgress();
    final savedCustomJson = await _settingsStore.loadCustomLevelsRaw();
    _editorBuilder.importJson(savedCustomJson);

    if (!mounted) return;
    setState(() {
      _settings = loadedSettings;
      _cameraRig.smoothEnabled = loadedSettings.smoothChapterPreviews;
      _campaign = CampaignController(
        initialChapter: loadedProgress.chapter,
        initialLevel: loadedProgress.level,
        languageCode: loadedSettings.languageCode,
        highestUnlockedChapter: loadedProgress.chapter,
        highestUnlockedLevel: loadedProgress.level,
      );
    });

    await _voiceEngine.speakBriefing(
      briefing: _campaign.currentLevel.preMissionLine,
      voiceEnabled: _settings.voiceEnabled,
      voiceVolume: _settings.voiceVolume,
      speechRate: _settings.speechRate,
      speechPitch: _settings.speechPitch,
    );
  }

  void _onTick(Duration elapsed) {
    final prev = _lastTick;
    _lastTick = elapsed;
    if (prev == null) return;

    final rawDt = (elapsed - prev).inMicroseconds / 1000000.0;
    final dt = rawDt.clamp(0.0, 0.1);
    if (dt <= 0.0) return;

    _cameraRig.advance(dt);

    final prevBagged = _campaign.currentLevel.baggedCount;
    final prevOutcome = _campaign.currentLevel.outcome;

    if (!_previewMode && !_faceToFaceMode && prevOutcome == HeistOutcome.inProgress) {
      _campaign.stepSimulation(
        moveX: _moveX * _settings.stickSensitivity,
        moveY: _moveY * _settings.stickSensitivity,
        dt: dt,
      );

      final nextSnap = _campaign.currentLevel;
      if (nextSnap.baggedCount > prevBagged) {
        _voiceEngine.triggerCue(
          cue: CueKind.lootBagged,
          sfxEnabled: _settings.sfxEnabled,
          sfxVolume: _settings.sfxVolume,
        );
      }

      if (prevOutcome != HeistOutcome.levelComplete &&
          nextSnap.outcome == HeistOutcome.levelComplete) {
        _voiceEngine.triggerCue(
          cue: CueKind.levelWon,
          sfxEnabled: _settings.sfxEnabled,
          sfxVolume: _settings.sfxVolume,
        );
        _settingsStore.saveProgress(
          chapter: nextSnap.chapter,
          level: nextSnap.level,
        );
      }
    }

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _selectChapterLevel(int chapter, int level) async {
    _campaign.selectLevel(chapter, level, forceUnlock: true);
    await _settingsStore.saveProgress(
      chapter: _campaign.currentChapter,
      level: _campaign.currentLevelNumber,
    );
    setState(() {
      _previewMode = true;
      _faceToFaceMode = true;
    });
    await _voiceEngine.speakBriefing(
      briefing: _campaign.currentLevel.preMissionLine,
      voiceEnabled: _settings.voiceEnabled,
      voiceVolume: _settings.voiceVolume,
      speechRate: _settings.speechRate,
      speechPitch: _settings.speechPitch,
    );
  }

  Future<void> _retryLevel() async {
    _campaign.retryCurrentLevel();
    await _voiceEngine.triggerCue(
      cue: CueKind.gadgetUsed,
      sfxEnabled: _settings.sfxEnabled,
      sfxVolume: _settings.sfxVolume,
    );
    setState(() {
      _moveX = 0.0;
      _moveY = 0.0;
      _previewMode = false;
      _faceToFaceMode = false;
    });
  }

  Future<void> _usePrimaryGadget() async {
    await _voiceEngine.triggerCue(
      cue: CueKind.gadgetUsed,
      sfxEnabled: _settings.sfxEnabled,
      sfxVolume: _settings.sfxVolume,
    );
    setState(() {
      _previewMode = false;
      _faceToFaceMode = false;
    });
  }

  Future<void> _openChaptersSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (_) => ChapterSelectorSheet(
        currentChapter: _campaign.currentChapter,
        currentLevel: _campaign.currentLevelNumber,
        onSelect: (ch, lv) => _selectChapterLevel(ch, lv),
      ),
    );
  }

  Future<void> _openSettingsScreen() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => OfflineSettingsScreen(
          initialSettings: _settings,
          onChanged: (updated) async {
            _cameraRig.smoothEnabled = updated.smoothChapterPreviews;
            final langChanged = updated.languageCode != _settings.languageCode;
            setState(() => _settings = updated);
            await _settingsStore.saveSettings(updated);
            if (langChanged) {
              _campaign.setLanguage(updated.languageCode);
            }
          },
        ),
      ),
    );
  }

  Future<void> _openEditorDialog() async {
    final created = _editorBuilder.createAndSanitizeCustomLevel(
      id: 'custom_${_editorBuilder.levels.length + 1}',
      title: 'Custom Heist ${_editorBuilder.levels.length + 1}',
      chapter: _campaign.currentChapter,
      level: _campaign.currentLevelNumber,
      theme: _campaign.currentLevel.chapterTheme,
      languageCode: _settings.languageCode,
      leadPartner: 'Nickie Heisst',
      includeProfessorVane: true,
    );
    await _settingsStore.saveCustomLevelsRaw(_editorBuilder.exportJson());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Sanitized & saved "${created.levelTitle}" offline (Bag ${created.bagCapacity} / Loot${created.lootItems.length}).',
        ),
      ),
    );
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _voiceEngine.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _campaign.currentLevel.sanitize();
    final camera = _faceToFaceMode
        ? _cameraRig.computeFaceToFaceCamera()
        : (_previewMode
            ? _cameraRig.computePreviewCamera(snapshot)
            : _cameraRig.computeGameplayCamera(snapshot));

    return Scaffold(
      body: Stack(
        children: [
          PureCodeSceneCanvas(
            snapshot: snapshot,
            camera: camera,
            faceToFaceMode: _faceToFaceMode,
          ),
          HeistHudOverlay(
            snapshot: snapshot,
            showSubtitles: _settings.showSubtitles,
            onRetry: _retryLevel,
            onOpenChapters: _openChaptersSheet,
            onOpenSettings: _openSettingsScreen,
            onOpenEditor: _openEditorDialog,
            onUseGadget: _usePrimaryGadget,
          ),
          if (_faceToFaceMode || _previewMode)
            Positioned(
              bottom: 16,
              left: 16,
              child: ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _faceToFaceMode = false;
                    _previewMode = false;
                  });
                },
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start Heist'),
              ),
            ),
          if (!_faceToFaceMode && !_previewMode)
            Positioned(
              bottom: 18,
              left: 18,
              child: Row(
                children: [
                  _MoveButton(
                    icon: Icons.arrow_back,
                    onHold: (active) => _moveX = active ? -1.0 : 0.0,
                  ),
                  const SizedBox(width: 6),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _MoveButton(
                        icon: Icons.arrow_upward,
                        onHold: (active) => _moveY = active ? -1.0 : 0.0,
                      ),
                      const SizedBox(height: 6),
                      _MoveButton(
                        icon: Icons.arrow_downward,
                        onHold: (active) => _moveY = active ? 1.0 : 0.0,
                      ),
                    ],
                  ),
                  const SizedBox(width: 6),
                  _MoveButton(
                    icon: Icons.arrow_forward,
                    onHold: (active) => _moveX = active ? 1.0 : 0.0,
                  ),
                ],
              ),
            ),
          if (snapshot.isComplete)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.72),
                child: Center(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${snapshot.levelTitle} Complete!',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Text('Loot Extracted: \$${snapshot.totalLootValue}'),
                          const SizedBox(height: 14),
                          FilledButton(
                            onPressed: () {
                              if (!_campaign.advanceToNextLevel()) {
                                _selectChapterLevel(1, 1);
                              } else {
                                setState(() {
                                  _faceToFaceMode = true;
                                  _previewMode = true;
                                });
                              }
                            },
                            child: const Text('Next Level'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        
