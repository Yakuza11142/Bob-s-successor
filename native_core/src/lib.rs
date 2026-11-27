#![no_std]

pub mod ai;
pub mod levels;
pub mod simulation;
pub mod types;

use core::cell::UnsafeCell;
use simulation::HeistEngine;
use types::{GadgetKind, OutcomeStatus, TOTAL_LEVELS};

struct EngineSlot(UnsafeCell<Option<HeistEngine>>);
unsafe impl Sync for EngineSlot {}

static ENGINE: EngineSlot = EngineSlot(UnsafeCell::new(None));

fn with_engine<R>(f: impl FnOnce(&mut HeistEngine) -> R, default: R) -> R {
    unsafe {
        let opt = &mut *ENGINE.0.get();
        match opt.as_mut() {
            Some(eng) => f(eng),
            None => default,
        }
    }
}

#[no_mangle]
pub extern "C" fn heist_init_level(chapter: usize, level: usize) -> u8 {
    let eng = HeistEngine::from_level(chapter, level);
    let status = eng.outcome as u8;
    unsafe {
        *ENGINE.0.get() = Some(eng);
    }
    status
}

#[no_mangle]
pub extern "C" fn heist_retry_level() -> u8 {
    with_engine(
        |eng| {
            eng.retry_level();
            eng.outcome as u8
        },
        OutcomeStatus::InProgress as u8,
    )
}

#[no_mangle]
pub extern "C" fn heist_set_player_flags(
    sneaking: u8,
    sprinting: u8,
    in_bright_light: u8,
    in_restricted_zone: u8,
    hidden_in_cover: u8,
) {
    with_engine(
        |eng| {
            eng.set_movement_input(
                0.0,
                0.0,
                sneaking != 0,
                sprinting != 0,
                in_bright_light != 0,
                in_restricted_zone != 0,
                hidden_in_cover != 0,
            );
        },
        (),
    )
}

#[no_mangle]
pub extern "C" fn heist_use_gadget(gadget_id: u8) -> u8 {
    let kind = match gadget_id {
        0 => GadgetKind::Noisemaker,
        1 => GadgetKind::LockPick,
        2 => GadgetKind::StealthAid,
        3 => GadgetKind::Donut,
        4 => GadgetKind::EnergyDrink,
        5 => GadgetKind::TeleportMine,
        6 => GadgetKind::DisguiseStaff,
        7 => GadgetKind::DisguiseGuard,
        8 => GadgetKind::DisguiseTech,
        _ => return 0,
    };
    with_engine(|eng| if eng.use_gadget(kind) { 1 } else { 0 }, 0)
}

#[no_mangle]
pub extern "C" fn heist_bag_nearby_loot(pickup_radius: f32) -> usize {
    with_engine(|eng| eng.try_bag_nearby_loot(pickup_radius), 0)
}

#[no_mangle]
pub extern "C" fn heist_step(move_x: f32, move_y: f32, dt: f32) -> u8 {
    with_engine(|eng| eng.step(move_x, move_y, dt) as u8, OutcomeStatus::InProgress as u8)
}

#[no_mangle]
pub extern "C" fn heist_player_x() -> f32 {
    with_engine(|eng| eng.player.pos.x, 0.0)
}

#[no_mangle]
pub extern "C" fn heist_player_y() -> f32 {
    with_engine(|eng| eng.player.pos.y, 0.0)
}

#[no_mangle]
pub extern "C" fn heist_bagged_count() -> usize {
    with_engine(|eng| eng.player.bagged_count, 0)
}

#[no_mangle]
pub extern "C" fn heist_bag_capacity() -> usize {
    with_engine(|eng| eng.player.bag_capacity, 0)
}

#[no_mangle]
pub extern "C" fn heist_total_loot_value() -> u32 {
    with_engine(|eng| eng.player.total_loot_value, 0)
}

#[no_mangle]
pub extern "C" fn heist_total_levels_count() -> usize {
    TOTAL_LEVELS
}
