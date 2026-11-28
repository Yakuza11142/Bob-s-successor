use crate::ai::update_max_guard;
use crate::math_no_std::{atan2_f32, sqrt_f32};
use crate::types::{
    GuardNode, HeistOutcome, LootItem, NoiseRipple, PlayerState, Point2, MAX_GADGETS_PER_LEVEL,
    MAX_GUARDS_PER_LEVEL, MAX_LOOT_PER_LEVEL, MAX_NOISE_RIPPLES,
};

pub struct HeistSimulation {
    pub chapter: u8,
    pub level: u8,
    pub bag_capacity: u8,
    pub bagged_count: u8,
    pub total_loot_value: u32,
    pub extraction_pos: Point2,
    pub extraction_radius: f32,
    pub outcome: HeistOutcome,
    pub player: PlayerState,
    pub guards: [GuardNode; MAX_GUARDS_PER_LEVEL],
    pub loot: [LootItem; MAX_LOOT_PER_LEVEL],
    pub ripples: [NoiseRipple; MAX_NOISE_RIPPLES],
    pub unlocked_gadgets: [bool; MAX_GADGETS_PER_LEVEL],
}

impl HeistSimulation {
    pub const fn new() -> Self {
        Self {
            chapter: 1,
            level: 1,
            bag_capacity: 8,
            bagged_count: 0,
            total_loot_value: 0,
            extraction_pos: Point2::new(22.0_f32, 22.0_f32),
            extraction_radius: 2.5_f32,
            outcome: HeistOutcome::InProgress,
            player: PlayerState {
                pos: Point2::new(2.0_f32, 2.0_f32),
                facing_angle: 0.0_f32,
                disguise_id: 0,
                in_hiding_spot: false,
                light_exposure: 0.5_f32,
            },
            guards: [GuardNode::empty(); MAX_GUARDS_PER_LEVEL],
            loot: [LootItem::empty(); MAX_LOOT_PER_LEVEL],
            ripples: [NoiseRipple::empty(); MAX_NOISE_RIPPLES],
            unlocked_gadgets: [false; MAX_GADGETS_PER_LEVEL],
        }
    }

    pub fn load_state(&mut self, state: HeistSimulation) {
        *self = state;
    }

    pub fn emit_noise(&mut self, pos: Point2, radius: f32) {
        for r in self.ripples.iter_mut() {
            if !r.active {
                *r = NoiseRipple {
                    active: true,
                    pos,
                    radius,
                    ttl: 1.2_f32,
                };
                return;
            }
        }
    }

    pub fn bag_nearby_loot(&mut self, pickup_radius: f32) -> u8 {
        let mut picked = 0_u8;
        for item in self.loot.iter_mut() {
            if item.active
                && !item.in_bag
                && !item.extracted
                && self.bagged_count < self.bag_capacity
                && self.player.pos.distance_to(item.pos) <= pickup_radius
            {
                item.in_bag = true;
                self.bagged_count += 1;
                self.total_loot_value += item.value;
                picked += 1;
            }
        }
        picked
    }

    pub fn use_gadget(&mut self, gadget_id: u8) -> bool {
        let idx = gadget_id as usize;
        if idx >= MAX_GADGETS_PER_LEVEL || !self.unlocked_gadgets[idx] {
            return false;
        }
        if gadget_id == 0 {
            self.emit_noise(
                Point2::new(self.player.pos.x + 3.0_f32, self.player.pos.y),
                7.5_f32,
            );
        } else if gadget_id >= 6 {
            self.player.disguise_id = gadget_id - 5;
        }
        true
    }

    pub fn step(&mut self, move_x: f32, move_y: f32, dt: f32) {
        if self.outcome != HeistOutcome::InProgress {
            return;
        }
        let safe_dt = if dt.is_finite() {
            dt.clamp(0.0_f32, 0.1_f32)
        } else {
            0.0_f32
        };
        if safe_dt <= 0.0_f32 {
            return;
        }

        let mx = if move_x.is_finite() {
            move_x.clamp(-1.0_f32, 1.0_f32)
        } else {
            0.0_f32
        };
        let my = if move_y.is_finite() {
            move_y.clamp(-1.0_f32, 1.0_f32)
        } else {
            0.0_f32
        };

        let mag = sqrt_f32(mx * mx + my * my);
        if mag > 0.001_f32 {
            let nx = mx / mag;
            let ny = my / mag;
            self.player.facing_angle = atan2_f32(ny, nx);
            self.player.pos.x = (self.player.pos.x + nx * 6.0_f32 * safe_dt).clamp(0.5_f32, 29.5_f32);
            self.player.pos.y = (self.player.pos.y + ny * 6.0_f32 * safe_dt).clamp(0.5_f32, 29.5_f32);
            self.emit_noise(self.player.pos, 2.8_f32);
        }

        self.bag_nearby_loot(2.0_f32);

        for r in self.ripples.iter_mut() {
            if r.active {
                r.ttl -= safe_dt;
                if r.ttl <= 0.0_f32 {
                    r.active = false;
                }
            }
        }

        for g in self.guards.iter_mut() {
            if update_max_guard(g, &self.player, &self.ripples, safe_dt) {
                self.outcome = HeistOutcome::CaughtByNpc;
                return;
            }
        }

        let in_extract = self.player.pos.distance_to(self.extraction_pos) <= self.extraction_radius;
        let all_required_bagged = self.loot.iter().all(|item| {
            !item.active || !item.required_for_extraction || item.in_bag || item.extracted
        });

        if in_extract && all_required_bagged {
            for item in self.loot.iter_mut() {
                if item.active && item.in_bag {
                    item.in_bag = false;
                    item.extracted = true;
                }
            }
            self.bagged_count = 0;
            self.outcome = HeistOutcome::LevelComplete;
        }
    }
}
