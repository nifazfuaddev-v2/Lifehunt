extends RefCounted
# The numbers to change when balancing. 1.0 means "as designed".

const ENEMY_LIFE = 1.5      # ordinary monsters
const ENEMY_DAMAGE = 1.3    # every monster and boss hit
const BOSS_LIFE = 2.2
# extra toughness that builds up with area level, full from level LATE_LEVEL
const LATE_LIFE = 0.6       # +60% monster and boss life
const LATE_DAMAGE = 0.3     # +30% damage
const LATE_LEVEL = 40

static func late(level, bonus) -> float:
	return 1.0 + bonus * clampf((level - 1.0) / (LATE_LEVEL - 1), 0.0, 1.0)
const BEAST_LIFE = 7.0      # Marked Beast life, times the life of its kind
const XP = 1.0
const XP_ABOVE = 0.18       # experience lost per level you are above the area (past the first)
const XP_BELOW = 0.2        # experience gained per level you are below it
const REFUND_GOLD = 10  # per character level, to refund a passive node

# sprinting (hold Shift), with no limit
const SPRINT_SPEED = 1.55

# the Hunt (endgame)
const HUNT_QUARRY_LIFE = 600000.0  # life of a quarry at level 57, before night and level
const MOONSILVER = 1.0
const MOONSET = 300.0      # seconds: finish sooner for half as much again

# stagger: fill the bar to leave a boss or Marked Beast helpless
const STAGGER_NEED = 0.22   # share of its life you must deal to fill the bar (higher = harder)
const STAGGER_PHYS = 1.5    # physical hits fill it faster
const STAGGER_TIME = 4.0    # seconds it stays helpless
const STAGGER_DAMAGE = 1.5  # damage it takes while helpless
const STAGGER_GROWTH = 1.3  # each break makes the next one harder

# perfect dodge: be hit during the first part of a dodge roll
const PERFECT_WINDOW = 0.16 # seconds (a whole roll is 0.26)
const PERFECT_DAMAGE = 0.3  # +30% damage
const PERFECT_TIME = 3.0
const PERFECT_STAGGER = 0.1 # share of the stagger bar

# crafting
const PART_CHANCE = 0.12    # an ordinary monster drops its part
const TEMPER_STEP = 0.08    # each temper level makes an item 8% stronger
const TEMPER_MAX = 5
const TEMPER_MOON_MAX = 10   # Moonsilver takes an item this far
const TEMPER_MOON = 6        # Moonsilver for +6, then 12, 18...
const TEMPER_PARTS = 4      # parts per level: 4, 8, 12...
const TEMPER_GOLD = 60
const IMBUE_PARTS = 8
const IMBUE_GOLD = 100

# ---------- open areas and loot ----------
const CROWD_XP = 0.55       # areas hold far more monsters, so each gives less
const UNIQUE_DROP = 0.0       # uniques never fall from ordinary monsters or chests
const UNIQUE_BOSS = 0.12      # chance a boss that has one drops it
const UNIQUE_VAULT = 0.25
const GEM_CHEST = 0.08  # chance of a Skill Gem from a rare chest
const FORGET_GOLD = 25  # per character level, to forget a skill     # chance a reliquary holds its unique
