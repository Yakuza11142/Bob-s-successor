import 'package:flutter/material.dart';
import '../campaign/chapter_catalog.dart';
import '../editor/custom_level_builder.dart';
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
    return SafeArea(
      child: ListView.builder(
        itemCount: ChapterCatalog.allChapters.length,
        itemBuilder: (context, idx) {
          final bp = ChapterCatalog.allChapters[idx];
          final selected = bp.chapterNumber == currentChapter;
          return ExpansionTile(
            initiallyExpanded: selected,
            title: Text('Ch.${bp.chapterNumber} • ${bp.theme}'),
            subtitle: Text(
              'Lead: ${bp.leadScientistOrPartner} & ${bp.secondaryPartner}'
              '${bp.hasProfessorVaneDiplomaScene ? " • Vane Diplomas" : ""}',
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (int lv = 1; lv <= 20; lv++)
                      ChoiceChip(
                        label: Text('Lv.$lv'),
                        selected: selected && lv == currentLevel,
                        onSelected: (_) {
                          onSelect(bp.chapterNumber, lv);
                          Navigator.of(context).pop();
                        },
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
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
      appBar: AppBar(title: const Text('Offline Settings (App & Web)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _langController,
            decoration: const InputDecoration(
              labelText: 'Language Code (default: en-US)',
              helperText:
                  'Any language supported with automatic offline en-US fallback',
            ),
            onSubmitted: (val) => _update(_draft.copyWith(languageCode: val)),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            title: const Text('Offline Voice / TTS'),
            value: _draft.voiceEnabled,
            onChanged: (v) => _update(_draft.copyWith(voiceEnabled: v)),
          ),
          SwitchListTile(
            title: const Text('Pure-Code Tactile Cues'),
            value: _draft.sfxEnabled,
            onChanged: (v) => _update(_draft.copyWith(sfxEnabled: v)),
          ),
          SwitchListTile(
            title: const Text('Smooth Chapter Previews'),
            value: _draft.smoothChapterPreviews,
            onChanged: (v) => _update(_draft.copyWith(smoothChapterPreviews: v)),
          ),
          SwitchListTile(
            title: const Text('Subtitles & Diploma Cards'),
            value: _draft.showSubtitles,
            onChanged: (v) => _update(_draft.copyWith(showSubtitles: v)),
          ),
          const SizedBox(height: 8),
          Text('Voice Volume: ${(_draft.voiceVolume * 100).round()}%'),
          Slider(
            value: _draft.voiceVolume,
            onChanged: (v) => _update(_draft.copyWith(voiceVolume: v)),
          ),
          Text(
            'Stick Sensitivity: ${_draft.stickSensitivity.toStringAsFixed(2)}x',
          ),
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

class CustomLevelEditorSheet extends StatefulWidget {
  final CustomLevelBuilder builder;
  final String languageCode;
  final ValueChanged<dynamic> onLevelCreated;

  const CustomLevelEditorSheet({
    super.key,
    required this.builder,
    required this.languageCode,
    required this.onLevelCreated,
  });

  @override
  State<CustomLevelEditorSheet> createState() => _CustomLevelEditorSheetState();
}

class _CustomLevelEditorSheetState extends State<CustomLevelEditorSheet> {
  final TextEditingController _titleCtrl =
      TextEditingController(text: 'Custom Heist');
  int _chapter = 1;
  int _level = 1;
  int _guards = 1;
  int _loot = 2;
  bool _includeVane = true;
  String _exportedJson = '';

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          shrinkWrap: true,
          children: [
            Text(
              'Pure-Code Level Builder & JSON Backup',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Level Title'),
            ),
            const SizedBox(height: 10),
            Text('Chapter: $_chapter / 60'),
            Slider(
              min: 1,
              max: 60,
              divisions: 59,
              value: _chapter.toDouble(),
              onChanged: (v) => setState(() => _chapter = v.round()),
            ),
            Text('Level: $_level / 20'),
            Slider(
              min: 1,
              max: 20,
              divisions: 19,
              value: _level.toDouble(),
              onChanged: (v) => setState(() => _level = v.round()),
            ),
            Text('Guards: $_guards'),
            Slider(
              min: 0,
              max: 8,
              divisions: 8,
              value: _guards.toDouble(),
              onChanged: (v) => setState(() => _guards = v.round()),
            ),
            Text('Loot Items: $_loot'),
            Slider(
              min: 1,
              max: 14,
              divisions: 13,
              value: _loot.toDouble(),
              onChanged: (v) => setState(() => _loot = v.round()),
            ),
            SwitchListTile(
              title: const Text('Include Professor Vane & Diplomas'),
              value: _includeVane,
              onChanged: (v) => setState(() => _includeVane = v),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      final snap = widget.builder.createAndSanitizeCustomLevel(
                        id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                        title: _titleCtrl.text,
                        chapter: _chapter,
                        level: _level,
                        guardCount: _guards,
                        lootCount: _loot,
                        languageCode: widget.languageCode,
                        includeProfessorVane: _includeVane,
                      );
                      setState(() {
                        _exportedJson = widget.builder.exportJson();
                      });
                      widget.onLevelCreated(snap);
                      Navigator.of(context).pop();
                    },
                    child: const Text('Sanitize & Save'),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _exportedJson = widget.builder.exportJson();
                    });
                  },
                  child: const Text('Export JSON'),
                ),
              ],
            ),
            if (_exportedJson.isNotEmpty) ...[
              const SizedBox(height: 10),
              SelectableText(
                _exportedJson,
                style: const TextStyle(fontSize: 11),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class CompletionOverlayCard extends StatelessWidget {
  final dynamic snapshot;
  final VoidCallback onNextLevel;
  final VoidCallback onRetryLevel;

  const CompletionOverlayCard({
    super.key,
    required this.snapshot,
    required this.onNextLevel,
    required this.onRetryLevel,
  });

  @override
  Widget build(BuildContext context) {
    final safe = snapshot.sanitize();
    return Container(
      color: Colors.black.withValues(alpha: 0.76),
      child: Center(
        child: Card(
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${safe.levelTitle} Complete',
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text('Extracted Loot Value: \$${safe.totalLootValue}'),
                const SizedBox(height: 16),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton(
                      onPressed: onRetryLevel,
                      child: const Text('Replay'),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: onNextLevel,
                      child: const Text('Next Level'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
