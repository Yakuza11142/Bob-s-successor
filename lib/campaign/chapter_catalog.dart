import '../app_contracts.dart';

class ChapterBlueprint {
  final int chapterNumber;
  final String theme;
  final String leadScientistOrPartner;
  final String secondaryPartner;
  final bool hasThiefCollegeArc;
  final bool hasProfessorVaneDiplomaScene;

  const ChapterBlueprint({
    required this.chapterNumber,
    required this.theme,
    required this.leadScientistOrPartner,
    required this.secondaryPartner,
    this.hasThiefCollegeArc = false,
    this.hasProfessorVaneDiplomaScene = false,
  });
}

class ChapterCatalog {
  static const List<String> _themes = [
    'Suburbs',
    'Downtown',
    'Secret Lab',
    'Playa Mafioso',
    'Shamville',
    'Seagull Bay',
    'Pilfer Peak',
    'Hauntington',
    'Metro Vaults',
    'Dockyard',
    'Clocktower District',
    'Night Museum',
    'Cyber Foundry',
    'Skyline Penthouse',
    'Underground Rail',
    'Botanical Glasshouse',
    'Observatory Ridge',
    'Harbor Customs',
    'Archives Wing',
    'Sovereign Citadel',
    'Neon Slums',
    'Titan Foundry',
    'Embassy Annex',
    'Submarine Drydock',
    'Crimson Casino',
    'Ironworks Sector',
    'Satellite Relay',
    'Catacomb Vault',
    'High-Speed Depot',
    'Command Bunker',
    'Diamond Exchange',
    'Solar Array',
    'Midnight Mint',
    'Frozen Outpost',
    'Aegis Fortress',
    'Quantum Lab',
    'Phantom Manor',
    'Orbital Launchpad',
    'Abyssal Refinery',
    'Bazaar Quarter',
    'Monsoon Docks',
    'Glass Skybridge',
    'Subterranean Metro',
    'Copper Foundry',
    'Heritage Manor',
    'Signal Tower',
    'Vault Alley',
    'Night Market',
    'Cargo Terminal',
    'Thermal Plant',
    'Mirror Gallery',
    'Harbor Lighthouse',
    'Cinder Works',
    'Archives Vault',
    'Crown Precinct',
    'Relay Basin',
    'Shadow Pier',
    'Iron Gate',
    'Citadel Spire',
    'Omega Core',
  ];

  static const List<String> _fieldPartners = [
    'Sam',
    'Don Cannelloni',
    'Dr. Thievious',
    'Manny Roswell',
    'Cassie',
    'Kaelen Mercer',
    'Nadia Osei',
    'Mateo Silva',
    'Mei-Ling Zhou',
    'Zara Al-Mansoor',
    'Henrik Lindholm',
  ];

  static final List<ChapterBlueprint> allChapters = List<ChapterBlueprint>.generate(
    kChapterCount,
    (index) {
      final ch = index + 1;
      final theme = _themes[index];
      final secondary = _fieldPartners[index % _fieldPartners.length];

      // Nickie Heisst is prioritized as the scientist across key chapters & milestones
      final bool nickieLeads = ch == 1 ||
          ch == 3 ||
          ch == 13 ||
          ch == 17 ||
          ch == 27 ||
          ch == 36 ||
          ch == 46 ||
          ch == 56 ||
          ch == 59 ||
          ch == 60 ||
          (ch % 5 == 0);

      final lead = nickieLeads ? 'Nickie Heisst' : 'Bob';
      final thiefCollege =
          ch == 1 || ch == 9 || ch == 19 || ch == 20 || ch == 35 || ch == 60;
      final professorVaneDiplomas =
          ch == 1 || ch == 9 || ch == 19 || ch == 60;

      return ChapterBlueprint(
        chapterNumber: ch,
        theme: theme,
        leadScientistOrPartner: lead,
        secondaryPartner: secondary,
        hasThiefCollegeArc: thiefCollege,
        hasProfessorVaneDiplomaScene: professorVaneDiplomas,
      );
    },
    growable: false,
  );

  static ChapterBlueprint blueprintFor(int chapter) {
    final safe = chapter.clamp(1, kChapterCount);
    return allChapters[safe - 1];
  }
}
