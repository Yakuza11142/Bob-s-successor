use crate::simulation::HeistSimulation;
use crate::types::{
    GimmickFlags, GuardNode, HeistOutcome, LevelConfig, LootItem, NpcAlertState, PlayerState,
    Point2, CHAPTER_COUNT, LEVELS_PER_CHAPTER, MAX_GADGETS_PER_LEVEL, MAX_GUARDS_PER_LEVEL,
    MAX_LOOT_PER_LEVEL,
};

#[inline]
fn clamp_u8(val: u8, min_v: u8, max_v: u8) -> u8 {
    if val < min_v {
        min_v
    } else if val > max_v {
        max_v
    } else {
        val
    }
}

pub fn level_config_for(chapter: u8, level: u8) -> LevelConfig {
    let ch = clamp_u8(chapter, 1, CHAPTER_COUNT);
    let lv = clamp_u8(level, 1, LEVELS_PER_CHAPTER);

    if ch == 1 && lv == 1 {
        return LevelConfig {
            chapter: 1,
            level: 1,
            bag_capacity: 8,
            guard_count: 0,
            loot_count: 1,
            extraction_pos: Point2::new(22.0_f32, 22.0_f32),
            extraction_radius: 2.6_f32,
            gimmicks: GimmickFlags::tutorial_defaults(),
        };
    }

    let global_idx: u32 = ((ch - 1) as u32) * (LEVELS_PER_CHAPTER as u32) + ((lv - 1) as u32);
    let extra_loot: u8 = ((global_idx / 95) as u8).min(11);
    let loot_count: u8 = (1_u8 + extra_loot).min((MAX_LOOT_PER_LEVEL as u8) - 2);

    let cap_from_ch: u8 = (8_u8 + (ch / 10)).min(16);
    let bag_capacity: u8 = if cap_from_ch < loot_count {
        loot_count
    } else {
        cap_from_ch
    };

    let guard_count: u8 = (1_u8 + ((global_idx / 55) as u8)).min(MAX_GUARDS_PER_LEVEL as u8);

    LevelConfig {
        chapter: ch,
        level: lv,
        bag_capacity,
        guard_count,
        loot_count,
        extraction_pos: Point2::new(25.0_f32, 25.0_f32),
        extraction_radius: 2.5_f32,
        gimmicks: GimmickFlags::from_chapter_level(ch, lv),
    }
}

pub fn generate_level(chapter: u8, level: u8) -> HeistSimulation {
    let cfg = level_config_for(chapter, level);
    let mut sim = HeistSimulation::new();

    sim.chapter = cfg.chapter;
    sim.level = cfg.level;
    sim.bag_capacity = cfg.bag_capacity;
    sim.bagged_count = 0;
    sim.total_loot_value = 0;
    sim.extraction_pos = cfg.extraction_pos;
    sim.extraction_radius = cfg.extraction_radius;
    sim.outcome = HeistOutcome::InProgress;
    sim.player = PlayerState {
        pos: Point2::new(2.0_f32, 2.0_f32),
        facing_angle: 0.0_f32,
        disguise_id: 0,
        in_hiding_spot: false,
        light_exposure: 0.4_f32,
    };

    let gadget_unlock_count = (3_usize + (cfg.chapter as usize / 8)).min(MAX_GADGETS_PER_LEVEL);
    for idx in 0..gadget_unlock_count {
        sim.unlocked_gadgets[idx] = true;
    }

    let loot_n = (cfg.loot_count as usize).min(MAX_LOOT_PER_LEVEL);
    for i in 0..loot_n {
        let is_last = i + 1 == loot_n;
        let x = if cfg.chapter == 1 && cfg.level == 1 {
            10.0_f32
        } else {
            (4.0_f32 + (i as f32) * 2.1_f32).clamp(3.0_f32, 26.0_f32)
        };
        let y = if cfg.chapter == 1 && cfg.level == 1 {
            10.0_f32
        } else {
            let mod_v = ((i as u32) * 3 + (cfg.chapter as u32) + (cfg.level as u32)) % 22;
            (3_u32 + mod_v) as f32
        };

        let val: u32 = if cfg.chapter == 1 && cfg.level == 1 {
            1500
        } else if is_last {
            1800 + (cfg.chapter as u32) * 45 + (cfg.level as u32) * 20
        } else {
            250 + (i as u32) * 75 + (cfg.chapter as u32) * 15
        };

        sim.loot[i] = LootItem {
            active: true,
            value: val,
            required_for_extraction: if cfg.chapter == 1 && cfg.level == 1 {
                true
            } else {
                is_last
            },
            pos: Point2::new(x, y),
            in_bag: false,
            extracted: false,
        };
    }

    let guard_n = (cfg.guard_count as usize).min(MAX_GUARDS_PER_LEVEL);
    for g in 0..guard_n {
        let gy = (5.0_f32 + (g as f32) * 2.8_f32).clamp(4.0_f32, 24.0_f32);
        sim.guards[g] = GuardNode {
            active: true,
            archetype: (g % 3) as u8,
            state: NpcAlertState::Patrol,
            pos: Point2::new(7.0_f32, gy),
            target_pos: Point2::new(14.0_f32, gy),
            facing_angle: 0.0_f32,
            alert_meter: 0.0_f32,
            sound_sensitivity: 2.0_f32,
            light_sensitivity: 2.0_f32,
        };
    }

    sim
}

pub fn generate_level_state(chapter: u8, level: u8) -> HeistSimulation {
    generate_level(chapter, level)
}
