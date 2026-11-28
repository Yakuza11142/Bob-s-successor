#![no_std]

pub mod math_no_std;
pub mod types;
pub mod ai;
pub mod levels;
pub mod simulation;

use levels::generate_level_state;
use simulation::HeistSimulation;
use types::{HeistOutcome, TOTAL_CAMPAIGN_LEVELS};

static mut GLOBAL_SIM: HeistSimulation = HeistSimulation::new();

#[no_mangle]
pub extern "C" fn heist_total_levels_count() -> u32 {
    TOTAL_CAMPAIGN_LEVELS
}

#[no_mangle]
pub extern "C" fn heist_init_level(chapter: u8, level: u8) -> u8 {
    unsafe {
        GLOBAL_SIM.load_state(generate_level_state(chapter, level));
        GLOBAL_SIM.outcome as u8
    }
}

#[no_mangle]
pub extern "C" fn heist_step(move_x: f32, move_y: f32, dt: f32) -> u8 {
    unsafe {
        GLOBAL_SIM.step(move_x, move_y, dt);
        GLOBAL_SIM.outcome as u8
    }
}

#[no_mangle]
pub extern "C" fn heist_bag_nearby_loot(pickup_radius: f32) -> u8 {
    unsafe { GLOBAL_SIM.bag_nearby_loot(pickup_radius) }
}

#[no_mangle]
pub extern "C" fn heist_use_gadget(gadget_id: u8) -> u8 {
    unsafe {
        if GLOBAL_SIM.use_gadget(gadget_id) {
            1
        } else {
            0
        }
    }
}

#[no_mangle]
pub extern "C" fn heist_is_complete() -> u8 {
    unsafe {
        if GLOBAL_SIM.outcome == HeistOutcome::LevelComplete {
            1
        } else {
            0
        }
    }
}
