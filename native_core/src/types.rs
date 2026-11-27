pub const TOTAL_CHAPTERS: usize = 60;
pub const LEVELS_PER_CHAPTER: usize = 20;
pub const TOTAL_LEVELS: usize = TOTAL_CHAPTERS * LEVELS_PER_CHAPTER; // 1,200

pub const MAX_GUARDS_PER_LEVEL: usize = 8;
pub const MAX_LOOT_PER_LEVEL: usize = 16;
pub const MAX_GADGETS_PER_LEVEL: usize = 9;
pub const MAX_NOISE_RIPPLES: usize = 8;

#[repr(u8)]
#[derive(Copy, Clone, Debug, PartialEq, Eq)]
pub enum NpcState {
    Patrol = 0,
    Investigate = 1,
    Suspicious = 2,
    AlertPursuit = 3,
}

#[repr(u8)]
#[derive(Copy, Clone, Debug, PartialEq, Eq)]
pub enum GuardArchetype {
    MaxGuard = 0,
    FastAgent = 1,
    MaxSentinel = 2,
}

#[repr(u8)]
#[derive(Copy, Clone, Debug, PartialEq, Eq)]
pub enum DisguiseType {
    None = 0,
    Staff = 1,
    Guard = 2,
    Tech = 3,
}

#[repr(u8)]
#[derive(Copy, Clone, Debug, PartialEq, Eq)]
pub enum GadgetKind {
    Noisemaker = 0,
    LockPick = 1,
    StealthAid = 2,
    Donut = 3,
    EnergyDrink = 4,
    TeleportMine = 5,
    DisguiseStaff = 6,
    DisguiseGuard = 7,
    DisguiseTech = 8,
}

#[repr(u8)]
#[derive(Copy, Clone, Debug, PartialEq, Eq)]
pub enum OutcomeStatus {
    InProgress = 0,
    LevelComplete = 1,
    CaughtByNpc = 2,
    AlarmTriggered = 3,
}

#[derive(Copy, Clone, Debug, PartialEq)]
pub struct Vec2 {
    pub x: f32,
    pub y: f32,
}

impl Vec2 {
    pub const fn new(x: f32, y: f32) -> Self {
        Self { x, y }
    }

    pub fn dist_sq(self, other: Self) -> f32 {
        let dx = self.x - other.x;
        let dy = self.y - other.y;
        dx * dx + dy * dy
    }

    pub fn dist(self, other: Self) -> f32 {
        self.dist_sq(other).sqrt()
    }
}

#[derive(Copy, Clone, Debug, PartialEq)]
pub struct NoiseRipple {
    pub active: bool,
    pub pos: Vec2,
    pub radius: f32,
    pub intensity: f32,
    pub ttl: f32,
}

impl NoiseRipple {
    pub const fn empty() -> Self {
        Self {
            active: false,
            pos: Vec2::new(0.0, 0.0),
            radius: 0.0,
            intensity: 0.0,
            ttl: 0.0,
        }
    }
}

#[derive(Copy, Clone, Debug, PartialEq)]
pub struct LootItem {
    pub id: u32,
    pub value: u32,
    pub required_for_extraction: bool,
    pub in_bag: bool,
    pub extracted: bool,
    pub pos: Vec2,
}

impl LootItem {
    pub const fn empty() -> Self {
        Self {
            id: 0,
            value: 0,
            required_for_extraction: false,
            in_bag: false,
            extracted: false,
            pos: Vec2::new(0.0, 0.0),
        }
    }
}

#[derive(Copy, Clone, Debug, PartialEq)]
pub struct GuardAgent {
    pub id: u32,
    pub archetype: GuardArchetype,
    pub state: NpcState,
    pub pos: Vec2,
    pub patrol_a: Vec2,
    pub patrol_b: Vec2,
    pub heading_to_b: bool,
    pub facing_angle: f32,
    pub base_speed: f32,
    pub sprint_multiplier: f32,
    pub view_distance: f32,
    pub fov_radians: f32,
    pub sound_sensitivity: f32,
    pub light_sensitivity: f32,
    pub alert_gain_multiplier: f32,
    pub alert_decay_per_sec: f32,
    pub search_duration_sec: f32,
    pub sweep_turn_speed_rad: f32,
    pub alert: f32,       // 0.0..=100.0
    pub search_timer: f32,
    pub target_pos: Vec2,
}

impl GuardAgent {
    pub const fn empty() -> Self {
        Self {
            id: 0,
            archetype: GuardArchetype::MaxGuard,
            state: NpcState::Patrol,
            pos: Vec2::new(0.0, 0.0),
            patrol_a: Vec2::new(0.0, 0.0),
            patrol_b: Vec2::new(0.0, 0.0),
            heading_to_b: true,
            facing_angle: 0.0,
            base_speed: 5.6,
            sprint_multiplier: 1.72,
            view_distance: 15.5,
            fov_radians: 2.136,
            sound_sensitivity: 2.0,
            light_sensitivity: 2.0,
            alert_gain_multiplier: 2.15,
            alert_decay_per_sec: 7.5,
            search_duration_sec: 5.0,
            sweep_turn_speed_rad: 2.9,
            alert: 0.0,
            search_timer: 0.0,
            target_pos: Vec2::new(0.0, 0.0),
        }
    }
}

#[derive(Copy, Clone, Debug, PartialEq)]
pub struct GimmickFlags {
    pub doors: bool,
    pub windows: bool,
    pub fences: bool,
    pub conveyors: bool,
    pub portals: bool,
    pub cctvs: u8,
    pub lasers: bool,
    pub buttons: bool,
    pub paint_footprints: bool,
    pub hiding_spots: bool,
}

impl GimmickFlags {
    pub const fn tutorial_1_1() -> Self {
        Self {
            doors: true,
            windows: false,
            fences: false,
            conveyors: false,
            portals: false,
            cctvs: 0,
            lasers: false,
            buttons: false,
            paint_footprints: false,
            hiding_spots: true,
        }
    }
}

#[derive(Copy, Clone, Debug, PartialEq)]
pub struct PlayerState {
    pub pos: Vec2,
    pub facing_angle: f32,
    pub sneaking: bool,
    pub sprinting: bool,
    pub hidden_in_cover: bool,
    pub in_bright_light: bool,
    pub in_restricted_zone: bool,
    pub in_extraction_zone: bool,
    pub disguise: DisguiseType,
    pub disguise_timer: f32,
    pub stealth_aid_timer: f32,
    pub speed_boost_timer: f32,
    pub bag_capacity: usize,
    pub bagged_count: usize,
    pub total_loot_value: u32,
    pub gadget_charges: [u8; MAX_GADGETS_PER_LEVEL],
    pub teleport_mine_active: bool,
    pub teleport_mine_pos: Vec2,
}

impl PlayerState {
    pub const fn new(bag_capacity: usize) -> Self {
        Self {
            pos: Vec2::new(2.0, 2.0),
            facing_angle: 0.0,
            sneaking: false,
            sprinting: false,
            hidden_in_cover: false,
            in_bright_light: false,
            in_restricted_zone: false,
            in_extraction_zone: false,
            disguise: DisguiseType::None,
            disguise_timer: 0.0,
            stealth_aid_timer: 0.0,
            speed_boost_timer: 0.0,
            bag_capacity,
            bagged_count: 0,
            total_loot_value: 0,
            gadget_charges: [0; MAX_GADGETS_PER_LEVEL],
            teleport_mine_active: false,
            teleport_mine_pos: Vec2::new(0.0, 0.0),
        }
    }
}

#[derive(Copy, Clone, Debug, PartialEq)]
pub struct LevelConfig {
    pub chapter: usize, // 1..=60
    pub level: usize,   // 1..=20
    pub bag_capacity: usize,
    pub extraction_pos: Vec2,
    pub extraction_radius: f32,
    pub gimmicks: GimmickFlags,
    pub loot_count: usize,
    pub loot: [LootItem; MAX_LOOT_PER_LEVEL],
    pub guard_count: usize,
    pub guards: [GuardAgent; MAX_GUARDS_PER_LEVEL],
    pub initial_gadgets: [u8; MAX_GADGETS_PER_LEVEL],
}

impl LevelConfig {
    pub fn empty(chapter: usize, level: usize) -> Self {
        Self {
            chapter,
            level,
            bag_capacity: 8,
            extraction_pos: Vec2::new(24.0, 24.0),
            extraction_radius: 2.5,
            gimmicks: GimmickFlags::tutorial_1_1(),
            loot_count: 0,
            loot: [LootItem::empty(); MAX_LOOT_PER_LEVEL],
            guard_count: 0,
            guards: [GuardAgent::empty(); MAX_GUARDS_PER_LEVEL],
            initial_gadgets: [0; MAX_GADGETS_PER_LEVEL],
        }
    }
}
