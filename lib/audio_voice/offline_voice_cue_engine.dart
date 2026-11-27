import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../app_contracts.dart';

enum CueKind {
  stepSoft,
  stepLoud,
  lootBagged,
  gadgetUsed,
  alarmAlert,
  extractionReady,
  levelWon,
  caughtFail,
}

class OfflineVoiceCueEngine {
  final FlutterTts _tts = FlutterTts();
  bool _ttsReady = false;

  Future<void> _initTts() async {
    if (_ttsReady) return;
    try {
      await _tts.setQueueMode(1);
      _ttsReady = true;
    } catch (_) {
      _ttsReady = false;
    }
  }

  /// Checks offline availability for the requested language and falls back to en-US.
  Future<String> resolveLanguage(String requestedLocale) async {
    await _initTts();
    final trimmed = requestedLocale.trim();
    final primary = trimmed.isEmpty ? kDefaultLocale : trimmed;

    if (!_ttsReady) return primary;

    try {
      final dynamic avail = await _tts.isLanguageAvailable(primary);
      if (avail == true || avail == 1) {
        return primary;
      }
    } catch (_) {}

    if (primary != kDefaultLocale) {
      try {
        final dynamic fallback = await _tts.isLanguageAvailable(kDefaultLocale);
        if (fallback == true || fallback == 1) {
          return kDefaultLocale;
        }
      } catch (_) {}
    }

    return primary;
  }

  Future<void> speakBriefing({
    required PreMissionSceneLine briefing,
    required bool voiceEnabled,
    required double voiceVolume,
    required double speechRate,
    required double speechPitch,
  }) async {
    if (!voiceEnabled || voiceVolume <= 0.0 || briefing.spokenLine.trim().isEmpty) {
      return;
    }
    await _initTts();
    if (!_ttsReady) return;

    final lang = await resolveLanguage(briefing.languageCode);
    try {
      await _tts.stop();
      await _tts.setLanguage(lang);
      await _tts.setVolume(voiceVolume.clamp(0.0, 1.0));
      await _tts.setSpeechRate(speechRate.clamp(0.1, 1.0));
      await _tts.setPitch(speechPitch.clamp(0.5, 2.0));
      await _tts.speak(briefing.spokenLine);
    } catch (_) {
      // Pure-code subtitles and tactile/haptic cues still deliver feedback offline.
    }
  }

  Future<void> stopSpeaking() async {
    if (!_ttsReady) return;
    try {
      await _tts.stop();
    } catch (_) {}
  }

  /// Pure-code tactile/system cue pulse (no external .wav or .mp3 files required).
  Future<void> triggerCue({
    required CueKind cue,
    required bool sfxEnabled,
    required double sfxVolume,
  }) async {
    if (!sfxEnabled || sfxVolume <= 0.0) return;
    try {
      switch (cue) {
        case CueKind.stepSoft:
          await HapticFeedback.selectionClick();
          break;
        case CueKind.stepLoud:
        case CueKind.gadgetUsed:
          await HapticFeedback.lightImpact();
          break;
        case CueKind.lootBagged:
        case CueKind.extractionReady:
          await HapticFeedback.mediumImpact();
          break;
        case CueKind.levelWon:
          await HapticFeedback.mediumImpact();
          unawaited(Future<void>.delayed(const Duration(milliseconds: 90), () {
            HapticFeedback.heavyImpact();
          }));
          break;
        case CueKind.alarmAlert:
        case CueKind.caughtFail:
          await HapticFeedback.heavyImpact();
          break;
      }
    } catch (_) {}
  }
}
