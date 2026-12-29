extends RefCounted
# The Hunt: the endgame. Pick a quarry at the drum in the village, find its three
# tracks before it will show itself, and take its head for Moonsilver.

const D = preload("res://scripts/data.gd")
const BAL = preload("res://scripts/balance.gd")

# reward is how much more Moonsilver (and loot) an omen is worth
const OMENS = {
	"blood": {"name": "Blood Moon", "text": "Everything hits 30% harder", "reward": 0.25},
	"hide": {"name": "Thick Hide", "text": "Everything has 40% more life", "reward": 0.25},
	"swift": {"name": "Swift Night", "text": "Monsters and quarry move 25% faster", "reward": 0.2},
	"pack": {"name": "Pack Hunt", "text": "More monsters, and far more rare ones", "reward": 0.25},
	"cunning": {"name": "Old Cunning", "text": "The quarry knows two more attacks", "reward": 0.25},
	"storm": {"name": "Nor'wester", "text": "Lightning hunts you the whole night", "reward": 0.2},
	"thirst": {"name": "Dry Night", "text": "Flasks refill half as fast", "reward": 0.2},
	"fire": {"name": "Burning Blood", "text": "Monsters burst into fire when they die", "reward": 0.2},
}
# attacks a quarry can learn for the Hunt, on top of its own
const TRICKS = ["strike", "stalk", "quake", "spokes", "cage", "sweep", "orbs", "pull"]
const MAX_NIGHT = 20
const TRACKS = 3

static func level_of(night):
	return 58 + 2 * (night - 1)

static func home_of(boss):
	for id in D.AREAS:
		if D.AREAS[id].boss == boss: return id
	return "last"

static func omen_count(night):
	return 1 if night < 5 else (2 if night < 10 else 3)

# three quarries to choose from
static func offers(night):
	var bosses = D.BOSSES.keys()
	bosses.shuffle()
	var out = []
	for i in 3:
		var omens = OMENS.keys()
		omens.shuffle()
		out.append({"boss": bosses[i], "night": night, "omens": omens.slice(0, omen_count(night))})
	return out

static func reward_bonus(contract):
	var total = 0.0
	for o in contract.omens: total += OMENS[o].reward
	return total

static func moonsilver(contract, before_moonset):
	var n = (3 + contract.night) * (1.0 + reward_bonus(contract))
	if before_moonset: n *= 1.5
	return int(round(n * BAL.MOONSILVER))

# average life and damage of a group of monster kinds
static func _average(kinds, key):
	var total = 0.0
	for k in kinds: total += D.MONSTERS[k][key]
	return total / kinds.size()

# the hunting ground: the quarry's homeland, with its monsters brought up to strength
static func area_for(contract):
	var home = D.AREAS[home_of(contract.boss)]
	var strong = D.AREAS["last"].monsters
	var tough = 1.0 + 0.04 * (contract.night - 1)
	return {"name": "The Hunt: " + home.name, "level": level_of(contract.night), "floor": home.floor.darkened(0.12), "wall": home.wall.darkened(0.18),
		"scene": home.get("scene", ""), "look": home_of(contract.boss), "monsters": home.monsters, "boss": contract.boss, "rooms": 9, "next": [],
		"hp_k": max(1.0, _average(strong, "hp") / _average(home.monsters, "hp")) * tough,
		"dmg_k": max(1.0, _average(strong, "dmg") / _average(home.monsters, "dmg")),
		"night": contract.night, "omens": contract.omens}
