import 'package:flutter/material.dart';

class ChapterBlueprint {
  final int chapterNumber;
  final String theme;
  final String layerName;
  final String leadScientistOrPartner;
  final String secondaryPartner;
  final bool hasProfessorVaneDiplomaScene;
  final Color floorPrimary;
  final Color floorSecondary;
  final Color wallTone;
  final Color accentColor;
  final List<String> activeLayers;

  const ChapterBlueprint({
    required this.chapterNumber,
    required this.theme,
    required this.layerName,
    required this.leadScientistOrPartner,
    required this.secondaryPartner,
    required this.hasProfessorVaneDiplomaScene,
    required this.floorPrimary,
    required this.floorSecondary,
    required this.wallTone,
    required this.accentColor,
    required this.activeLayers,
  });

  bool get hasThiefCollegeArc => hasProfessorVaneDiplomaScene;
}

class ChapterCatalog {
  static const List<String> _themes = [
    'Starter Safehouse & Tutorial',
    'Suburban Manor',
    'City Bank Vaults',
    'Museum of Antiquities',
    'Research Lab Wing',
    'Thief College Courtyard',
    'Casino Penthouse',
    'Midnight Art Gallery',
    'Dockyard Cargo Depot',
    'Metro Transit Hub',
    'Clocktower Observatory',
    'Diplomatic Embassy',
    'Luxury Hotel Suites',
    'Botanical Glasshouse',
    'Underground Bunker',
    'Tech Expo Hall',
    'Royal Jeweler Arcade',
    'Broadcast Tower',
    'Archives Wing',
    'Auction House',
    'Cryo Storage Facility',
    'Skyscraper Executive Floor',
    'Harbor Customs Pier',
    'Subway Maintenance Yard',
    'Emerald Conservatory',
    'Laser Security Vault',
    'Press & Media Compound',
    'Old Foundry Works',
    'Grand Opera House',
    'Solar Relay Station',
    'Diamond Exchange',
    'Rail Yard Freight',
    'Ancient Relics Hall',
    'Nightclub VIP Deck',
    'Pharma R&D Labs',
    'Airfield Hangar',
    'Marble Courthouse',
    'Crimson Casino Floor',
    'Server Citadel',
    'Lighthouse & Cove',
    'Fashion Atelier',
    'Quantum Vault',
    'Train Station Concourse',
    'Heritage Library',
    'Port Authority',
    'Penthouse Atrium',
    'Radar Command',
    'Gold Bullion Reserve',
    'Stealth Training Range',
    'Neon Arcade District',
    'Biotech Greenhouse',
    'Skybridge Terminal',
    'Monolith Treasury',
    'Midnight Bazaar',
    'Subterranean Lockbox',
    'Executive Boardroom',
    'Orbital Launch Bay',
    'Sovereign Archive',
    'Master Thief Summit',
    'Grand Finale Vault',
  ];

  static const List<String> _partners = [
    'Nickie Heisst',
    'Mateo Silva',
    'Professor Vane',
    'Dr. Elena Rostova',
    'Marcus Vance',
    'Sora Takahashi',
  ];

  static final List<ChapterBlueprint> allChapters = List<ChapterBlueprint>.generate(
    60,
    (index) {
      final ch = index + 1;
      final theme = _themes[index];
      final partner = _partners[index % _partners.length];
      final secondary = _partners[(index + 2) % _partners.length];
      final hasVane = ch % 5 == 0 ||
          partner == 'Professor Vane' ||
          secondary == 'Professor Vane';

      final hue = (index * 23.0) % 360.0;
      final floorPrimary = HSLColor.fromAHSL(1.0, hue, 0.24, 0.22).toColor();
      final floorSecondary = HSLColor.fromAHSL(1.0, hue, 0.28, 0.15).toColor();
      final wallTone =
          HSLColor.fromAHSL(1.0, (hue + 14) % 360.0, 0.20, 0.28).toColor();
      final accentColor =
          HSLColor.fromAHSL(1.0, (hue + 42) % 360.0, 0.82, 0.56).toColor();

      final layers = <String>[
        '3D Wall & Window Layer',
        '3D Perspective Floor & Grid Layer',
        '3D Loot Gems & Extraction Pad Layer',
        if (ch > 1) '3D Guard Patrol & Vision Cone Layer',
        if (ch >= 3) '3D Security Cameras & Sound Ripple Layer',
        if (ch >= 6) '3D Laser Grids & Pressure Pads Layer',
        if (ch >= 10) '3D High-Value Vault Layer',
      ];

      return ChapterBlueprint(
        chapterNumber: ch,
        theme: theme,
        layerName: 'Layer ${((index % 6) + 1)}: $theme',
        leadScientistOrPartner: partner,
        secondaryPartner: secondary,
        hasProfessorVaneDiplomaScene: hasVane,
        floorPrimary: floorPrimary,
        floorSecondary: floorSecondary,
        wallTone: wallTone,
        accentColor: accentColor,
        activeLayers: layers,
      );
    },
  );

  static ChapterBlueprint forChapter(int chapter) {
    final safeIdx = (chapter - 1).clamp(0, allChapters.length - 1);
    return allChapters[safeIdx];
  }

  static ChapterBlueprint blueprintFor(int chapter) => forChapter(chapter);
}
