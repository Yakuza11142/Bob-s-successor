use crate::ai::step_max_npc;
use crate::levels::generate_level;
use crate::types::{
    DisguiseType, GadgetKind, LevelConfig, NoiseRipple, OutcomeStatus, PlayerState, Vec2,
    MAX_GADGETS_PER_LEVEL, MAX_GUARDS_PER_LEVEL, MAX_LOOT_PER_LEVEL, MAX_NOISE_RIPPLES,
};

#[derive(Copy, Clone, Debug, PartialEq)]
pub struct HeistEngine {
    pub config: LevelConfig,
    pub player: PlayerState,
    pub ripples: [NoiseRipple; MAX_NOISE_RIPPLES],
    pub alarm_active: bool,
    pub outcome: OutcomeStatus,
    pub elapsed_sec: f32,
}

impl HeistEngine {
    pub fn from_level(chapter: usize, level: usize) -> Self {
        let cfg = generate_level(chapter, level);
        let mut player = PlayerState::new(cfg.bag_capacity);
        player.gadget_charges = cfg.initial_gadgets;
        player.pos = Vec2::new(2.0, 2.0);
        Self {
            config: cfg,
            player,
            ripples: [NoiseRipple::empty(); MAX_NOISE_RIPPLES],
            alarm_active: false,
            outcome: OutcomeStatus::InProgress,
            elapsed_sec: 0.0,
        }
    }

    pub fn retry_level(&mut self) {
        *self = Self::from_level(self.config.chapter, self.config.level);
    }

    fn emit_noise(&mut self, pos: Vec2, radius: f32, intensity: f32, ttl: f32) {
        for r in self.ripples.iter_mut() {
            if !r.active || r.ttl <= 0.0 {
                *r = NoiseRipple {
                    active: true,
                    pos,
                    radius,
                    intensity,
                    ttl,
                };
                return;
            }
        }
        // Overwrite oldest/shortest ripple if full
        let mut min_idx = 0;
        for i in 1..MAX_NOISE_RIPPLES {
            if self.ripples[i].ttl < self.ripples[min_idx].ttl {
                min_idx = i;
            }
        }
        self.ripples[min_idx] = NoiseRipple {
            active: true,
            pos,
            radius,
            intensity,
            ttl,
        };
    }

    pub fn set_movement_input(
        &mut self,
        move_x: f32,
        move_y: f32,
        sneaking: bool,
        sprinting: bool,
        in_bright_light: bool,
        in_restricted_zone: bool,
        hidden_in_cover: bool,
    ) {
        if self.outcome != OutcomeStatus::InProgress {
            return;
        }
        let mx = if move_x.is_finite() { move_x.clamp(-1.0, 1.0) } else { 0.0 };
        let my = if move_y.is_finite() { move_y.clamp(-1.0, 1.0) } else { 0.0 };
        let mag = (mx * mx + my * my).sqrt();
        if mag > 0.001 {
            let nx = mx / mag;
            let ny = my / mag;
            self.player.facing_angle = ny.atan2(nx);
        }
        self.player.sneaking = sneaking && !sprinting;
        self.player.sprinting = sprinting;
        self.player.in_bright_light = in_bright_light;
        self.player.in_restricted_zone = in_restricted_zone;
        self.player.hidden_in_cover = hidden_in_cover;
    }

    pub fn use_gadget(&mut self, kind: GadgetKind) -> bool {
        if self.outcome != OutcomeStatus::InProgress {
            return false;
        }
        let idx = kind as usize;
        if idx >= MAX_GADGETS_PER_LEVEL || self.player.gadget_charges[idx] == 0 {
            return false;
        }
        self.player.gadget_charges[idx] = self.player.gadget_charges[idx].saturating_sub(1);

        match kind {
            GadgetKind::Noisemaker => {
                self.emit_noise(self.player.pos, 16.0, 1.4, 2.5);
            }
            GadgetKind::LockPick => {
                self.emit_noise(self.player.pos, 4.5, 0.4, 0.8);
            }
            GadgetKind::StealthAid => {
                self.player.stealth_aid_timer = 10.0;
            }
            GadgetKind::Donut => {
                self.emit_noise(self.player.pos, 11.0, 1.0, 3.0);
            }
            GadgetKind::EnergyDrink => {
                self.player.speed_boost_timer = 8.0;
            }
            GadgetKind::TeleportMine => {
                if !self.player.teleport_mine_active {
                    self.player.teleport_mine_active = true;
                    self.player.teleport_mine_pos = self.player.pos;
                } else {
                    let dest = self.player.teleport_mine_pos;
                    self.player.pos = dest;
                    self.player.teleport_mine_active = false;
                    self.emit_noise(dest, 5.0, 0.5, 0.8);
                }
            }
            GadgetKind::DisguiseStaff => {
                self.player.disguise = DisguiseType::Staff;
                self.player.disguise_timer = 18.0;
            }
            GadgetKind::DisguiseGuard => {
                self.player.disguise = DisguiseType::Guard;
                self.player.disguise_timer = 18.0;
            }
            GadgetKind::DisguiseTech => {
                self.player.disguise = DisguiseType::Tech;
                self.player.disguise_timer = 18.0;
            }
        }
        true
    }

    pub fn try_bag_nearby_loot(&mut self, pickup_radius: f32) -> usize {
        if self.outcome != OutcomeStatus::InProgress {
            return 0;
        }
        let r_sq = pickup_radius.max(0.5) * pickup_radius.max(0.5);
        let mut newly_bagged = 0;

        for i in 0..self.config.loot_count {
            if self.player.bagged_count >= self.player.bag_capacity {
                break;
            }
            let item = &mut self.config.loot[i];
            if !item.in_bag && !item.extracted && item.pos.dist_sq(self.player.pos) <= r_sq {
                item.in_bag = true;
                self.player.bagged_count = self.player.bagged_count.saturating_add(1);
                self.player.total_loot_value =
                    self.player.total_loot_value.saturating_add(item.value);
                newly_bagged += 1;
            }
        }

        if newly_bagged > 0 {
            self.emit_noise(self.player.pos, 3.0, 0.35, 0.6);
        }
        newly_bagged
    }

    pub fn has_all_required_loot(&self) -> bool {
        for i in 0..self.config.loot_count {
            let item = &self.config.loot[i];
            if item.required_for_extraction && !item.in_bag && !item.extracted {
                return false;
            }
        }
        true
    }

    pub fn step(&mut self, move_x: f32, move_y: f32, dt: f32) -> OutcomeStatus {
        let dt = if dt.is_finite() { dt.clamp(0.0, 0.1) } else { 0.0 };
        if self.outcome != OutcomeStatus::InProgress || dt <= 0.0 {
            return self.outcome;
        }

        self.elapsed_sec += dt;

        // Tick player timers
        if self.player.disguise_timer > 0.0 {
            self.player.disguise_timer = (self.player.disguise_timer - dt).max(0.0);
            if self.player.disguise_timer == 0.0 {
                self.player.disguise = DisguiseType::None;
            }
        }
        if self.player.stealth_aid_timer > 0.0 {
            self.player.stealth_aid_timer = (self.player.stealth_aid_timer - dt).max(0.0);
        }
        if self.player.speed_boost_timer > 0.0 {
            self.player.speed_boost_timer = (self.player.speed_boost_timer - dt).max(0.0);
        }

        // Move player inside bounded 30x30 arena
        let mx = if move_x.is_finite() { move_x.clamp(-1.0, 1.0) } else { 0.0 };
        let my = if move_y.is_finite() { move_y.clamp(-1.0, 1.0) } else { 0.0 };
        let mag = (mx * mx + my * my).sqrt();
        if mag > 0.001 {
            let nx = mx / mag;
            let ny = my / mag;
            self.player.facing_angle = ny.atan2(nx);

            let mut speed = 6.2_f32;
            if self.player.sneaking {
                speed *= 0.58;
            } else if self.player.sprinting {
                speed *= 1.38;
            }
            if self.player.speed_boost_timer > 0.0 {
                speed *= 1.25;
            }

            let next_x = (self.player.pos.x + nx * speed * dt).clamp(0.5, 29.5);
            let next_y = (self.player.pos.y + ny * speed * dt).clamp(0.5, 29.5);
            self.player.pos = Vec2::new(next_x, next_y);

            if self.player.sprinting {
                self.emit_noise(self.player.pos, 9.0, 0.85, 0.9);
            } else if !self.player.sneaking {
                self.emit_noise(self.player.pos, 4.0, 0.35, 0.5);
            }
        }

        // Tick noise ripples
        for r in self.ripples.iter_mut() {
            if r.active {
                r.ttl -= dt;
                if r.ttl <= 0.0 {
                    *r = NoiseRipple::empty();
                }
            }
        }

        // Step MAX NPCs
        let mut caught = false;
        let g_count = self.config.guard_count.min(MAX_GUARDS_PER_LEVEL);
        for g_idx in 0..g_count {
            step_max_npc(
                &mut self.config.guards[g_idx],
                &self.player,
                &self.ripples,
                dt,
                &mut self.alarm_active,
                &mut caught,
            );
        }

        if caught {
            self.outcome = OutcomeStatus::CaughtByNpc;
            return self.outcome;
        }

        // Extraction zone check
        let in_extract =
            self.player.pos.dist(self.config.extraction_pos) <= self.config.extraction_radius;
        self.player.in_extraction_zone = in_extract;

        if in_extract && self.has_all_required_loot() {
            for i in 0..self.config.loot_count {
                if self.config.loot[i].in_bag {
                    self.config.loot[i].in_bag = false;
                    self.config.loot[i].extracted = true;
                }
            }
            self.player.bagged_count = 0;
            self.outcome = OutcomeStatus::LevelComplete;
            return self.outcome;
        }

        self.outcome = OutcomeStatus::InProgress;
        self.outcome
    }
}
