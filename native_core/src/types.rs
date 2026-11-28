use crate::math_no_std::sqrt_f32;

pub const CHAPTER_COUNT: u8 = 60;
pub const TOTAL_CHAPTERS: u8 = CHAPTER_COUNT;
pub const LEVELS_PER_CHAPTER: u8 = 20;
pub const TOTAL_CAMPAIGN_LEVELS: u32 = 1200;

pub const MAX_GUARDS_PER_LEVEL: usize = 8;
pub const MAX_LOOT_PER_LEVEL: usize = 16;
pub const MAX_GADGETS_PER_LEVEL: usize = 9;
pub const MAX_NOISE_RIPPLES: usize = 12;

#[repr(u8)]
#[derive(Copy, Clone, PartialEq, Eq)]
pub enum NpcAlertState {
    Patrol = 0,
    Investigate = 1,
    Suspicious = 2,
    AlertPursuit = 3,
}

pub type NpcState = NpcAlertState;

#[repr(u8)]
#[derive(Copy, Clone, PartialEq, Eq)]
pub enum GuardArchetype {
    MaxGuard = 0,
    MaxSentinel = 1,
    FastAgent = 2,
}

#[repr(u8)]
#[derive(Copy, Clone, PartialEq, Eq)]
pub enum HeistOutcome {
    InProgress = 0,
    LevelComplete = 1,
    CaughtByNpc = 2,
    AlarmTriggered = 3,
}

#[repr(C)]
#[derive(Copy, Clone)]
pub struct Point2 {
    pub x: f32,
    pub y: f32,
}

pub type Vec2 = Point2;

impl Point2 {
    pub const fn new(x: f32, y: f32) -> Self {
        Self { x, y }
    }

    #[inline]
    pub fn dist_sq(self, other: Point2) -> f32 {
        let dx = self.x - other.x;
        let dy = self.y - other.y;
        dx * dx + dy * dy
    }

    #[inline]
    pub fn distance_to(self, other: Point2) -> f32 {
        sqrt_f32(self.dist_sq(other))
    }
}

#[repr(C)]
#[derive(Copy, Clone)]
pub struct GimmickFlags {
    pub doors: bool,
    pub windows: bool,
    pub fences: bool,
    pub conveyors: bool,
    pub portals: bool,
    pub cctvs: bool,
    pub lasers: bool,
    pub buttons: bool,
    pub paint_footprints: bool,
    pub hiding_spots: bool,
}

impl GimmickFlags {
    pub const fn tutorial_defaults() -> Self {
        Self {
            doors: true,
            windows: false,
            fences: false,
            conveyors: false,
            portals: false,
            cctvs: false,
            lasers: false,
            buttons: false,
            paint_footprints: false,
            hiding_spots: true,
        }
    }

    pub const fn from_chapter_level(chapter: u8, level: u8) -> Self {
        Self {
            doors: true,
            windows: level >= 2 || chapter >= 1,
            fences: chapter >= 2,
            conveyors: chapter >= 3,
            portals: chapter >= 4,
            cctvs: chapter >= 1,
            lasers: chapter >= 2,
            buttons: chapter >= 2,
            paint_footprints: chapter >= 5,
            hiding_spots: true,
        }
    }
}

#[repr(C)]
#[derive(Copy, Clone)]
pub struct LevelConfig {
    pub chapter: u8,
    pub level: u8,
    pub bag_capacity: u8,
    pub guard_count: u8,
    pub loot_count: u8,
    pub extraction_pos: Point2,
    pub extraction_radius: f32,
    pub gimmicks: GimmickFlags,
}

#[repr(C)]
#[derive(Copy, Clone)]
pub struct PlayerState {
    pub pos: Point2,
    pub facing_angle: f32,
    pub disguise_id: u8,
    pub in_hiding_spot: bool,
    pub light_exposure: f32,
}

#[repr(C)]
#[derive(Copy, Clone)]
pub struct GuardNode {
    pub active: bool,
    pub archetype: u8,
    pub state: NpcAlertState,
    pub pos: Point2,
    pub target_pos: Point2,
    pub facing_angle: f32,
    pub alert_meter: f32,
    pub sound_sensitivity: f32,
    pub light_sensitivity: f32,
}

pub type GuardAgent = GuardNode;

impl GuardNode {
    pub const fn empty() -> Self {
        Self {
            active: false,
            archetype: GuardArchetype::MaxGuard as u8,
            state: NpcAlertState::Patrol,
            pos: Point2::new(0.0_f32, 0.0_f32),
            target_pos: Point2::new(0.0_f32, 0.0_f32),
            facing_angle: 0.0_f32,
            alert_meter: 0.0_f32,
            sound_sensitivity: 2.0_f32,
            light_sensitivity: 2.0_f32,
        }
    }
}

#[repr(C)]
#[derive(Copy, Clone)]
pub struct LootItem {
    pub active: bool,
    pub value: u32,
    pub required_for_extraction: bool,
    pub pos: Point2,
    pub in_bag: bool,
    pub extracted: bool,
}

impl LootItem {
    pub const fn empty() -> Self {
        Self {
            active: false,
            value: 0,
            required_for_extraction: false,
            pos: Point2::new(0.0_f32, 0.0_f32),
            in_bag: false,
            extracted: false,
        }
    }
}

#[repr(C)]
#[derive(Copy, Clone)]
pub struct NoiseRipple {
    pub active: bool,
    pub pos: Point2,
    pub radius: f32,
    pub ttl: f32,
}

impl NoiseRipple {
    pub const fn empty() -> Self {
        Self {
            active: false,
            pos: Point2::new(0.0_f32, 0.0_f32),
            radius: 0.0_f32,
            ttl: 0.0_f32,
        }
    }
}
