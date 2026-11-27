use crate::types::{
    GimmickFlags, GuardAgent, GuardArchetype, LevelConfig, LootItem, NpcState, Vec2,
    LEVELS_PER_CHAPTER, MAX_GADGETS_PER_LEVEL, MAX_GUARDS_PER_LEVEL, MAX_LOOT_PER_LEVEL,
    TOTAL_CHAPTERS,
};

pub fn sanitize_level(mut cfg: LevelConfig) -> LevelConfig {
    cfg.chapter = cfg.chapter.clamp(1, TOTAL_CHAPTERS);
    cfg.level = cfg.level.clamp(1, LEVELS_PER_CHAPTER);

    let is_tutorial = cfg.chapter == 1 && cfg.level == 1;

    if is_tutorial {
        cfg.guard_count = 0;
        for g in cfg.guards.iter_mut() {
            *g = GuardAgent::empty();
        }
        cfg.gimmicks = GimmickFlags::tutorial_1_1();

        cfg.loot_count = 1;
        cfg.loot[0] = LootItem {
            id: 1_010_001,
            value: 1500,
            required_for_extraction: true,
            in_bag: false,
            extracted: false,
            pos: Vec2::new(10.0, 10.0),
        };
        for item in cfg.loot.iter_mut().skip(1) {
            *item = LootItem::empty();
        }

        if cfg.bag_capacity < 1 {
            cfg.bag_capacity = 8;
        }
        if cfg.extraction_radius < 1.5 {
            cfg.extraction_radius = 2.5;
        }
        return cfg;
    }

    // Clamp counts to static capacity
    cfg.guard_count = cfg.guard_count.clamp(1, MAX_GUARDS_PER_LEVEL);
    cfg.loot_count = cfg.loot_count.clamp(1, MAX_LOOT_PER_LEVEL);

    // Ensure at least one required objective item exists
    let mut has_required = false;
    for i in 0..cfg.loot_count {
        if cfg.loot[i].id == 0 {
            cfg.loot[i].id = ((cfg.chapter * 1000 + cfg.level * 20 + i + 1)) as u32;
        }
        if cfg.loot[i].value == 0 {
            cfg.loot[i].value = (500 + cfg.chapter * 25 + cfg.level * 10) as u32;
        }
        cfg.loot[i].in_bag = false;
        cfg.loot[i].extracted = false;
        if cfg.loot[i].required_for_extraction {
            has_required = true;
        }
    }
    if !has_required {
        cfg.loot[cfg.loot_count - 1].required_for_extraction = true;
    }

    // Bag capacity must always accommodate at least all loot items in the level
    if cfg.bag_capacity < cfg.loot_count {
        cfg.bag_capacity = cfg.loot_count;
    }

    // Sanitize guards
    for g_idx in 0..cfg.guard_count {
        let g = &mut cfg.guards[g_idx];
        if g.id == 0 {
            g.id = ((cfg.chapter * 10000 + cfg.level * 100 + g_idx + 1)) as u32;
        }
        g.state = NpcState::Patrol;
        g.alert = 0.0;
        g.search_timer = 0.0;
        if g.base_speed < 2.0 || g.base_speed > 12.0 {
            g.base_speed = 5.6;
        }
        if g.sprint_multiplier < 1.2 || g.sprint_multiplier > 2.5 {
            g.sprint_multiplier = 1.72;
        }
        if g.view_distance < 4.0 || g.view_distance > 22.0 {
            g.view_distance = 15.5;
        }
        if g.fov_radians < 0.5 || g.fov_radians > core::f32::consts::PI {
            g.fov_radians = 2.136;
        }
        if g.sound_sensitivity < 0.5 {
            g.sound_sensitivity = 2.0;
        }
        if g.light_sensitivity < 0.5 {
            g.light_sensitivity = 2.0;
        }
        if g.alert_gain_multiplier < 0.5 {
            g.alert_gain_multiplier = 2.15;
        }
        if g.search_duration_sec < 1.0 {
            g.search_duration_sec = 5.0;
        }
        if g.sweep_turn_speed_rad < 0.5 {
            g.sweep_turn_speed_rad = 2.9;
        }
        if g.alert_decay_per_sec < 1.0 {
            g.alert_decay_per_sec = 7.5;
        }
    }

    if cfg.extraction_radius < 1.5 {
        cfg.extraction_radius = 2.5;
    }

    cfg
}

pub fn generate_level(chapter: usize, level: usize) -> LevelConfig {
    let ch = chapter.clamp(1, TOTAL_CHAPTERS);
    let lv = level.clamp(1, LEVELS_PER_CHAPTER);
    let mut cfg = LevelConfig::empty(ch, lv);

    if ch == 1 && lv == 1 {
        cfg.bag_capacity = 8;
        cfg.extraction_pos = Vec2::new(22.0, 22.0);
        cfg.extraction_radius = 2.6;
        cfg.initial_gadgets[0] = 2; // 2 noisemakers
        cfg.initial_gadgets[1] = 2; // 2 lockpicks
        return sanitize_level(cfg);
    }

    let global_idx = (ch - 1) * LEVELS_PER_CHAPTER + (lv - 1);
    let scale = (1.0_f32 + (global_idx as f32) * 0.0003).min(1.35);

    let extra_loot = (global_idx / 95).min(11);
    let loot_total = (extra_loot + 1).min(MAX_LOOT_PER_LEVEL);
    cfg.loot_count = loot_total;
    cfg.bag_capacity = (8 + (ch / 10)).min(MAX_LOOT_PER_LEVEL).max(loot_total);

    for i in 0..loot_total {
        let is_last = i == loot_total - 1;
        let offset = (i as f32) * 2.2 + 4.0;
        cfg.loot[i] = LootItem {
            id: ((ch * 1000 + lv * 20 + i + 1)) as u32,
            value: if is_last {
                (1600 + ch * 50 + lv * 25) as u32
            } else {
                (250 + i * 70 + ch * 15) as u32
            },
            required_for_extraction: is_last,
            in_bag: false,
            extracted: false,
            pos: Vec2::new(offset.min(26.0), ((i * 3 + ch) % 24 + 3) as f32),
        };
    }

    let guard_total = (1 + (global_idx / 55)).min(MAX_GUARDS_PER_LEVEL);
    cfg.guard_count = guard_total;

    for g in 0..guard_total {
        let arch = match g % 3 {
            0 => GuardArchetype::MaxSentinel,
            1 => GuardArchetype::FastAgent,
            _ => GuardArchetype::MaxGuard,
        };
        let y_lane = (5.0 + (g as f32) * 2.8).min(24.0);
        cfg.guards[g] = GuardAgent {
            id: ((ch * 10000 + lv * 100 + g + 1)) as u32,
            archetype: arch,
            state: NpcState::Patrol,
            pos: Vec2::new(7.0, y_lane),
            patrol_a: Vec2::new(6.0, y_lane),
            patrol_b: Vec2::new(20.0, y_lane),
            heading_to_b: (g % 2) == 0,
            facing_angle: 0.0,
            base_speed: 5.6 * scale,
            sprint_multiplier: 1.72,
            view_distance: (15.5 * scale).min(16.5),
            fov_radians: 2.136,
            sound_sensitivity: 2.0,
            light_sensitivity: 2.0,
            alert_gain_multiplier: 2.15,
            alert_decay_per_sec: 7.5,
            search_duration_sec: 5.0,
            sweep_turn_speed_rad: 2.9,
            alert: 0.0,
            search_timer: 0.0,
            target_pos: Vec2::new(20.0, y_lane),
        };
    }

    cfg.gimmicks = GimmickFlags {
        doors: true,
        windows: ch >= 1 || lv >= 2,
        fences: ch >= 2,
        conveyors: ch >= 3,
        portals: ch >= 4,
        cctvs: if ch >= 1 {
            (1 + (ch / 20)).min(2) as u8
        } else {
            0
        },
        lasers: ch >= 2,
        buttons: ch >= 2,
        paint_footprints: ch >= 5,
        hiding_spots: true,
    };

    for idx in 0..MAX_GADGETS_PER_LEVEL {
        let charges = if idx < (2 + ch / 8).min(MAX_GADGETS_PER_LEVEL) {
            2
        } else {
            0
        };
        cfg.initial_gadgets[idx] = charges;
    }

    cfg.extraction_pos = Vec2::new(25.0, 25.0);
    cfg.extraction_radius = 2.5;

    sanitize_level(cfg)
}
