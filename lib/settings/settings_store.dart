import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../app_contracts.dart';

class GameSettingsData {
  final String languageCode;
  final bool voiceEnabled;
  final bool sfxEnabled;
  final bool musicEnabled;
  final double voiceVolume;
  final double sfxVolume;
  final double musicVolume;
  final double speechRate;
  final double speechPitch;
  final double stickSensitivity;
  final bool smoothChapterPreviews;
  final bool showSubtitles;

  const GameSettingsData({
    this.languageCode = kDefaultLocale,
    this.voiceEnabled = true,
    this.sfxEnabled = true,
    this.musicEnabled = true,
    this.voiceVolume = 0.9,
    this.sfxVolume = 0.85,
    this.musicVolume = 0.7,
    this.speechRate = 0.5,
    this.speechPitch = 1.0,
    this.stickSensitivity = 1.0,
    this.smoothChapterPreviews = true,
    this.showSubtitles = true,
  });

  GameSettingsData copyWith({
    String? languageCode,
    bool? voiceEnabled,
    bool? sfxEnabled,
    bool? musicEnabled,
    double? voiceVolume,
    double? sfxVolume,
    double? musicVolume,
    double? speechRate,
    double? speechPitch,
    double? stickSensitivity,
    bool? smoothChapterPreviews,
    bool? showSubtitles,
  }) {
    return GameSettingsData(
      languageCode: (languageCode ?? this.languageCode).trim().isEmpty
          ? kDefaultLocale
          : (languageCode ?? this.languageCode).trim(),
      voiceEnabled: voiceEnabled ?? this.voiceEnabled,
      sfxEnabled: sfxEnabled ?? this.sfxEnabled,
      musicEnabled: musicEnabled ?? this.musicEnabled,
      voiceVolume: (voiceVolume ?? this.voiceVolume).clamp(0.0, 1.0),
      sfxVolume: (sfxVolume ?? this.sfxVolume).clamp(0.0, 1.0),
      musicVolume: (musicVolume ?? this.musicVolume).clamp(0.0, 1.0),
      speechRate: (speechRate ?? this.speechRate).clamp(0.1, 1.0),
      speechPitch: (speechPitch ?? this.speechPitch).clamp(0.5, 2.0),
      stickSensitivity:
          (stickSensitivity ?? this.stickSensitivity).clamp(0.4, 2.5),
      smoothChapterPreviews:
          smoothChapterPreviews ?? this.smoothChapterPreviews,
      showSubtitles: showSubtitles ?? this.showSubtitles,
    );
  }

  Map<String, dynamic> toJson() => {
        'languageCode': languageCode,
        'voiceEnabled': voiceEnabled,
        'sfxEnabled': sfxEnabled,
        'musicEnabled': musicEnabled,
        'voiceVolume': voiceVolume,
        'sfxVolume': sfxVolume,
        'musicVolume': musicVolume,
        'speechRate': speechRate,
        'speechPitch': speechPitch,
        'stickSensitivity': stickSensitivity,
        'smoothChapterPreviews': smoothChapterPreviews,
        'showSubtitles': showSubtitles,
      };

  factory GameSettingsData.fromJson(Map<String, dynamic> map) {
    const def = GameSettingsData();
    final rawLang = (map['languageCode'] as String?)?.trim() ?? '';
    return GameSettingsData(
      languageCode: rawLang.isEmpty ? kDefaultLocale : rawLang,
      voiceEnabled: (map['voiceEnabled'] as bool?) ?? def.voiceEnabled,
      sfxEnabled: (map['sfxEnabled'] as bool?) ?? def.sfxEnabled,
      musicEnabled: (map['musicEnabled'] as bool?) ?? def.musicEnabled,
      voiceVolume:
          ((map['voiceVolume'] as num?)?.toDouble() ?? def.voiceVolume)
              .clamp(0.0, 1.0),
      sfxVolume: ((map['sfxVolume'] as num?)?.toDouble() ?? def.sfxVolume)
          .clamp(0.0, 1.0),
      musicVolume:
          ((map['musicVolume'] as num?)?.toDouble() ?? def.musicVolume)
              .clamp(0.0, 1.0),
      speechRate: ((map['speechRate'] as num?)?.toDouble() ?? def.speechRate)
          .clamp(0.1, 1.0),
      speechPitch:
          ((map['speechPitch'] as num?)?.toDouble() ?? def.speechPitch)
              .clamp(0.5, 2.0),
      stickSensitivity: ((map['stickSensitivity'] as num?)?.toDouble() ??
              def.stickSensitivity)
          .clamp(0.4, 2.5),
      smoothChapterPreviews: (map['smoothChapterPreviews'] as bool?) ??
          def.smoothChapterPreviews,
      showSubtitles: (map['showSubtitles'] as bool?) ?? def.showSubtitles,
    );
  }
}

class OfflineSettingsStore {
  static const String _settingsKey = 'stealth_heist_settings_v1';
  static const String _progressKey = 'stealth_heist_progress_v1';
  static const String _customLevelsKey = 'stealth_heist_custom_levels_v1';

  Future<GameSettingsData> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_settingsKey);
      if (raw == null || raw.isEmpty) return const GameSettingsData();
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return GameSettingsData.fromJson(decoded);
      }
    } catch (_) {}
    return const GameSettingsData();
  }

  Future<void> saveSettings(GameSettingsData settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
    } catch (_) {}
  }

  Future<({int chapter, int level})> loadProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_progressKey);
      if (raw == null || raw.isEmpty) return (chapter: 1, level: 1);
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final ch = ((decoded['chapter'] as int?) ?? 1).clamp(1, kChapterCount);
        final lv = ((decoded['level'] as int?) ?? 1).clamp(1, kLevelsPerChapter);
        return (chapter: ch, level: lv);
      }
    } catch (_) {}
    return (chapter: 1, level: 1);
  }

  Future<void> saveProgress({required int chapter, required int level}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _progressKey,
        jsonEncode({
          'chapter': chapter.clamp(1, kChapterCount),
          'level': level.clamp(1, kLevelsPerChapter),
        }),
      );
    } catch (_) {}
  }

  Future<String> loadCustomLevelsRaw() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_customLevelsKey) ?? '[]';
    } catch (_) {
      return '[]';
    }
  }

  Future<void> saveCustomLevelsRaw(String jsonListString) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_customLevelsKey, jsonListString);
    } catch (_) {}
  }
}
