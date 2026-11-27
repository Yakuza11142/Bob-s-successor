use crate::types::{
    DisguiseType, GuardAgent, GuardArchetype, NoiseRipple, NpcState, PlayerState, Vec2,
    MAX_NOISE_RIPPLES,
};

fn normalize_angle(mut a: f32) -> f32 {
    let two_pi = core::f32::consts::PI * 2.0;
    while a > core::f32::consts::PI {
        a -= two_pi;
    }
    while a < -core::f32::consts::PI {
        a += two_pi;
    }
    a
}

fn move_toward(current: Vec2, goal: Vec2, max_step: f32) -> (Vec2, bool, f32) {
    let dx = goal.x - current.x;
    let dy = goal.y - current.y;
    let dist_sq = dx * dx + dy * dy;
    let angle = dy.atan2(dx);
    if max_step <= 0.0 || dist_sq <= max_step * max_step {
        return (goal, true, angle);
    }
    let dist = dist_sq.sqrt();
    let ratio = max_step / dist;
    (
        Vec2::new(current.x + dx * ratio, current.y + dy * ratio),
        false,
        angle,
    )
}

fn can_see_player(guard: &GuardAgent, player: &PlayerState) -> (bool, f32) {
    if player.hidden_in_cover && player.stealth_aid_timer > 0.0 {
        return (false, 0.0);
    }
    if player.hidden_in_cover && !player.in_bright_light {
        return (false, 0.0);
    }

    let dx = player.pos.x - guard.pos.x;
    let dy = player.pos.y - guard.pos.y;
    let dist = (dx * dx + dy * dy).sqrt();

    let light_mult = if player.in_bright_light {
        1.0 + 0.22 * (guard.light_sensitivity - 1.0).max(0.0)
    } else {
        0.78
    };
    let stealth_mult = if player.stealth_aid_timer > 0.0 {
        0.45
    } else if player.sneaking {
        0.65
    } else {
        1.0
    };

    let effective_range = (guard.view_distance * light_mult * stealth_mult).max(2.0);
    if dist > effective_range {
        return (false, 0.0);
    }

    let angle_to_player = dy.atan2(dx);
    let delta = normalize_angle(angle_to_player - guard.facing_angle).abs();
    let effective_fov = if player.in_bright_light {
        guard.fov_radians * 1.12
    } else {
        guard.fov_radians
    };

    if delta > effective_fov * 0.5 {
        return (false, 0.0);
    }

    // Disguise lowers detection unless sprinting or in restricted zone
    let mut disguise_factor = 1.0_f32;
    match (guard.archetype, player.disguise) {
        (GuardArchetype::MaxSentinel, _) => disguise_factor = 1.15,
        (_, DisguiseType::Guard) | (_, DisguiseType::Staff) | (_, DisguiseType::Tech) => {
            disguise_factor = if player.sprinting {
                0.95
            } else if player.in_restricted_zone {
                0.55
            } else {
                0.22
            };
        }
        (_, DisguiseType::None) => disguise_factor = 1.0,
    }

    let proximity = (1.0 - (dist / effective_range)).clamp(0.15, 1.0);
    let strength = proximity * light_mult * disguise_factor;
    (strength > 0.08, strength)
}

fn strongest_heard_noise(
    guard: &GuardAgent,
    ripples: &[NoiseRipple; MAX_NOISE_RIPPLES],
) -> Option<(Vec2, f32)> {
    let mut best_pos: Option<Vec2> = None;
    let mut best_score = 0.0_f32;

    for r in ripples.iter() {
        if !r.active || r.ttl <= 0.0 || r.radius <= 0.0 {
            continue;
        }
        let d = guard.pos.dist(r.pos);
        let heard_radius = r.radius * (1.0 + 0.45 * (guard.sound_sensitivity - 1.0).max(0.0));
        if d <= heard_radius {
            let atten = (1.0 - (d / heard_radius)).clamp(0.05, 1.0);
            let score = r.intensity * atten * guard.sound_sensitivity;
            if score > best_score {
                best_score = score;
                best_pos = Some(r.pos);
            }
        }
    }

    best_pos.map(|p| (p, best_score))
}

pub fn step_max_npc(
    guard: &mut GuardAgent,
    player: &PlayerState,
    ripples: &[NoiseRipple; MAX_NOISE_RIPPLES],
    dt: f32,
    alarm_active: &mut bool,
    caught_out: &mut bool,
) {
    let dt = dt.clamp(0.0, 0.1);
    if dt == 0.0 {
        return;
    }

    let (can_see, sight_strength) = can_see_player(guard, player);
    let heard = strongest_heard_noise(guard, ripples);

    if can_see {
        guard.target_pos = player.pos;
        let gain = sight_strength * 68.0 * guard.alert_gain_multiplier * dt;
        guard.alert = (guard.alert + gain).clamp(0.0, 100.0);
        if guard.alert >= 85.0 {
            guard.state = NpcState::AlertPursuit;
            *alarm_active = true;
        } else if guard.alert >= 35.0 {
            guard.state = NpcState::Suspicious;
        } else {
            guard.state = NpcState::Investigate;
        }
        guard.search_timer = guard.search_duration_sec;
    } else if let Some((noise_pos, noise_score)) = heard {
        guard.target_pos = noise_pos;
        let noise_gain = noise_score * 16.0 * dt;
        guard.alert = (guard.alert + noise_gain).clamp(0.0, 100.0);
        if guard.state != NpcState::AlertPursuit {
            guard.state = if guard.alert >= 45.0 {
                NpcState::Suspicious
            } else {
                NpcState::Investigate
            };
        }
        guard.search_timer = guard.search_duration_sec;
    } else {
        guard.alert = (guard.alert - guard.alert_decay_per_sec * dt).clamp(0.0, 100.0);
        if guard.alert <= 1.0 && guard.search_timer <= 0.0 {
            guard.state = NpcState::Patrol;
        }
    }

    match guard.state {
        NpcState::Patrol => {
            let goal = if guard.heading_to_b {
                guard.patrol_b
            } else {
                guard.patrol_a
            };
            let (next_pos, arrived, angle) = move_toward(guard.pos, goal, guard.base_speed * dt);
            guard.pos = next_pos;
            guard.facing_angle = angle;
            if arrived {
                guard.heading_to_b = !guard.heading_to_b;
            }
        }
        NpcState::Investigate | NpcState::Suspicious => {
            let speed = guard.base_speed
                * if guard.state == NpcState::Suspicious {
                    1.22
                } else {
                    1.05
                };
            let (next_pos, arrived, angle) = move_toward(guard.pos, guard.target_pos, speed * dt);
            guard.pos = next_pos;
            if arrived {
                guard.search_timer = (guard.search_timer - dt).max(0.0);
                guard.facing_angle =
                    normalize_angle(guard.facing_angle + guard.sweep_turn_speed_rad * dt);
                if guard.search_timer <= 0.0 && guard.alert < 15.0 {
                    guard.state = NpcState::Patrol;
                }
            } else {
                guard.facing_angle = angle;
            }
        }
        NpcState::AlertPursuit => {
            let chase_mult = if player.sprinting {
                guard.sprint_multiplier
            } else {
                1.38
            };
            let (next_pos, arrived, angle) =
                move_toward(guard.pos, guard.target_pos, guard.base_speed * chase_mult * dt);
            guard.pos = next_pos;
            guard.facing_angle = angle;
            if arrived && !can_see {
                guard.search_timer = (guard.search_timer - dt).max(0.0);
                if guard.search_timer <= 0.0 {
                    guard.state = NpcState::Suspicious;
                }
            }
        }
    }

    // Catch radius check when player is not invisibly hidden
    let catch_dist = if guard.state == NpcState::AlertPursuit {
        1.35
    } else {
        1.0
    };
    let not_hidden = !(player.hidden_in_cover && player.stealth_aid_timer > 0.0);
    if not_hidden && guard.pos.dist(player.pos) <= catch_dist && guard.alert >= 50.0 {
        *caught_out = true;
    }
}
