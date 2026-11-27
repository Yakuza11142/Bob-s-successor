import 'package:flutter/material.dart';
import 'app_contracts.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const StealthHeistApp());
}

class StealthHeistApp extends StatelessWidget {
  const StealthHeistApp({super.key});

  @override
  Widget build(BuildContext context) {
    final seedSnapshot = _buildSeedLevel1Snapshot();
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
      home: _OfflineBootScaffold(initialSnapshot: seedSnapshot),
    );
  }

  LevelSnapshot _buildSeedLevel1Snapshot() {
    return const LevelSnapshot(
      chapter: 1,
      level: 1,
      chapterTheme: 'Suburbs',
      levelTitle: 'Ch.1 Suburbs • Lv.1 (Golden Scepter Entry)',
      bagCapacity: 8,
      baggedCount: 0,
      totalLootValue: 0,
      playerPos: Point2D(2.0, 2.0),
      extractionPos: Point2D(22.0, 22.0),
      extractionRadius: 2.6,
      inExtractionZone: false,
      alarmActive: false,
      outcome: HeistOutcome.inProgress,
      preMissionLine: PreMissionSceneLine(
        primarySpeaker: 'Bob',
        secondarySpeaker: 'Professor Vane',
        languageCode: kDefaultLocale,
        spokenLine:
            'Bob: "Thief college said start easy—zero guards, one Golden Scepter." Professor Vane: "Let us see if your diplomas mean anything out here."',
        thiefCollegeReference: true,
        showProfessorDiplomas: true,
        diplomaTitles: [
          'Master of Silent Footsteps',
          'Honors in Lock-Picking & Shadows',
        ],
      ),
      activeGadgets: ['lockpick', 'noisemaker'],
      activeGimmicks: {
        'doors': true,
        'windows': false,
        'fences': false,
        'conveyors': false,
        'portals': false,
        'cctvs': false,
        'lasers': false,
        'buttons': false,
        'paintFootprints': false,
        'hidingSpots': true,
      },
      lootItems: [
        LootNode(
          id: 'ch1_lv1_golden_scepter',
          label: 'Golden Scepter',
          value: 1500,
          requiredForExtraction: true,
          position: Point2D(10.0, 10.0),
        ),
      ],
      guards: [],
    ).sanitize();
  }
}

class _OfflineBootScaffold extends StatelessWidget {
  final LevelSnapshot initialSnapshot;

  const _OfflineBootScaffold({required this.initialSnapshot});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(initialSnapshot.levelTitle),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              child: Text(
                'Bag ${initialSnapshot.baggedCount}/${initialSnapshot.bagCapacity}',
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Offline Pure-Code Engine • $kTotalCampaignLevels Levels ($kChapterCount x $kLevelsPerChapter)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Text(initialSnapshot.preMissionLine.spokenLine),
            const SizedBox(height: 12),
            Text(
              'Lead Scientist Priority: Nickie Heisst | Guards in 1-1: ${initialSnapshot.guards.length} | Locale: ${initialSnapshot.preMissionLine.languageCode}',
            ),
          ],
        ),
      ),
    );
  }
}
