// lib/ui/heist_screens.dart
import 'package:flutter/material.dart';
import '../app_contracts.dart';
import '../campaign/chapter_catalog.dart';
import '../settings/settings_store.dart';

class ChapterSelectorSheet extends StatelessWidget {
  final int currentChapter;
  final int currentLevel;
  final void Function(int chapter, int level) onSelect;

  const ChapterSelectorSheet({
    super.key,
    required this.currentChapter,
    required this.currentLevel,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: ChapterCatalog.allChapters.length,
      itemBuilder: (context, idx) {
        final bp = ChapterCatalog.allChapters[idx];
        final isSelected = bp.chapterNumber == currentChapter;
        return ListTile(
          selected: isSelected,
          title: Text('Ch.${bp.chapterNumber} • ${bp.theme}'),
          subtitle: Text(
            'Lead: ${bp.leadScientistOrPartner} & ${bp.secondaryPartner}'
            '${bp.hasProfessorVaneDiplomaScene ? " • Vane Diplomas" : ""}',
          ),
          trailing: Text('Lv.$currentLevel/20'),
          onTap: () {
            onSelect(bp.chapterNumber, 1);
            Navigator.of(context).pop();
          },
        );
      },
    );
  }
}

class OfflineSettingsScreen extends StatefulWidget {
  final GameSettingsData initialSettings;
  final ValueChanged<GameSettingsData> onChanged;

  const OfflineSettingsScreen({
    super.key,
    required this.initialSettings,
    required this.onChanged,
  });

  @override
  State<OfflineSettingsScreen> createState() => _OfflineSettingsScreenState();
}

class _OfflineSettingsScreenState extends State<OfflineSettingsScreen> {
  late GameSettingsData _draft;
  late final TextEditingController _langController;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialSettings;
    _langController = TextEditingController(text: _draft.languageCode);
  }

  @override
  void dispose() {
    _langController.dispose();
    super.dispose();
  }

  void _update(GameSettingsData next) {
    setState(() => _draft = next);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Offline Game Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _langController,
            decoration: const InputDecoration(
              labelText: 'Voice & Dialogue Language (default: en-US)',
              helperText: 'Enter any BCP-47 locale (e.g., en-US, es-ES, fr-FR, ja-JP)',
            ),
            onSubmitted: (val) => _update(_draft.copyWith(languageCode: val)),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            title: const Text('Spoken Voice / TTS'),
            value: _draft.voiceEnabled,
            onChanged: (v) => _update(_draft.copyWith(voiceEnabled: v)),
          ),
          SwitchListTile(
            title: const Text('Pure-Code Sound / Tactile Cues'),
            value: _draft.sfxEnabled,
            onChanged: (v) => _update(_draft.copyWith(sfxEnabled: v)),
          ),
          SwitchListTile(
            title: const Text('Smooth Chapter Previews'),
            value: _draft.smoothChapterPreviews,
            onChanged: (v) => _update(_draft.copyWith(smoothChapterPreviews: v)),
          ),
          SwitchListTile(
            title: const Text('Dialogue & Diploma Subtitles'),
            value: _draft.showSubtitles,
            onChanged: (v) => _update(_draft.copyWith(showSubtitles: v)),
          ),
          const SizedBox(height: 8),
          Text('Voice Volume: ${(_draft.voiceVolume * 100).round()}%'),
          Slider(
            value: _draft.voiceVolume,
            onChanged: (v) => _update(_draft.copyWith(voiceVolume: v)),
          ),
          Text('Stick Sensitivity: ${_draft.stickSensitivity.toStringAsFixed(2)}x'),
          Slider(
            min: 0.4,
            max: 2.5,
            value: _draft.stickSensitivity,
            onChanged: (v) => _update(_draft.copyWith(stickSensitivity: v)),
          ),
        ],
      ),
    );
  }
}
