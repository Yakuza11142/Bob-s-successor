use crate::math_no_std::{atan2_f32, cos_f32, sin_f32, sqrt_f32};
use crate::types::{GuardNode, NoiseRipple, NpcAlertState, PlayerState, Point2};

#[inline]
fn normalize_angle(mut a: f32) -> f32 {
    const PI: f32 = 3.1415927_f32;
    const TWO_PI: f32 = 6.2831855_f32;
    while a > PI {
        a -= TWO_PI;
    }
    while a < -PI {
        a += TWO_PI;
    }
    a
}

pub fn update_max_guard(
    guard: &mut GuardNode,
    player: &PlayerState,
    ripples: &[NoiseRipple],
    dt: f32,
) -> bool {
    if !guard.active {
        return false;
    }

    let dx_t = guard.target_pos.x - guard.pos.x;
    let dy_t = guard.target_pos.y - guard.pos.y;
    let dist_t_sq = dx_t * dx_t + dy_t * dy_t;
    if dist_t_sq > 0.04_f32 {
        let angle = atan2_f32(dy_t, dx_t);
        guard.facing_angle = angle;
        let speed = match guard.state {
            NpcAlertState::AlertPursuit => 4.6_f32,
            NpcAlertState::Investigate | NpcAlertState::Suspicious => 3.1_f32,
            NpcAlertState::Patrol => 2.1_f32,
        };
        let dist = sqrt_f32(dist_t_sq);
        let step = (speed * dt).min(dist);
        guard.pos.x += cos_f32(angle) * step;
        guard.pos.y += sin_f32(angle) * step;
    }

    let mut stimulus = 0.0_f32;

    if !player.in_hiding_spot {
        let dx = player.pos.x - guard.pos.x;
        let dy = player.pos.y - guard.pos.y;
        let dist = sqrt_f32(dx * dx + dy * dy);
        let vision_range = 10.5_f32 * (0.55_f32 + player.light_exposure * 0.65_f32);
        if dist <= vision_range {
            let angle_to_player = atan2_f32(dy, dx);
            let diff = normalize_angle(angle_to_player - guard.facing_angle).abs();
            if diff <= 0.72_f32 {
                let disguise_factor = if player.disguise_id > 0 { 0.35_f32 } else { 1.0_f32 };
                let closeness = (1.0_f32 - (dist / vision_range)).clamp(0.15_f32, 1.0_f32);
                stimulus += closeness * guard.light_sensitivity * disguise_factor * 68.0_f32 * dt;
                guard.target_pos = player.pos;
            }
        }
    }

    for ripple in ripples.iter() {
        if !ripple.active || ripple.radius <= 0.0_f32 {
            continue;
        }
        let dx = ripple.pos.x - guard.pos.x;
        let dy = ripple.pos.y - guard.pos.y;
        let dist = sqrt_f32(dx * dx + dy * dy);
        let effective_range = ripple.radius * (0.65_f32 + guard.sound_sensitivity * 0.35_f32);
        if dist <= effective_range {
            let proximity = (1.0_f32 - (dist / effective_range)).clamp(0.15_f32, 1.0_f32);
            stimulus += proximity * guard.sound_sensitivity * 52.0_f32 * dt;
            guard.target_pos = ripple.pos;
        }
    }

    if stimulus > 0.0_f32 {
        guard.alert_meter = (guard.alert_meter + stimulus).min(100.0_f32);
    } else {
        guard.alert_meter = (guard.alert_meter - 16.0_f32 * dt).max(0.0_f32);
    }

    guard.state = if guard.alert_meter >= 80.0_f32 {
        NpcAlertState::AlertPursuit
    } else if guard.alert_meter >= 45.0_f32 {
        NpcAlertState::Suspicious
    } else if guard.alert_meter >= 15.0_f32 {
        NpcAlertState::Investigate
    } else {
        NpcAlertState::Patrol
    };

    !player.in_hiding_spot
        && guard.state == NpcAlertState::AlertPursuit
        && guard.pos.distance_to(Point2::new(player.pos.x, player.pos.y)) <= 1.15_f32
}
