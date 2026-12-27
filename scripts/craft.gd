extends RefCounted
# Crafting: monster parts, boss trophies and what the village smith makes of them.

const PARTS = {
	"hide": {"name": "Tough Hide", "color": Color(0.75, 0.5, 0.35), "from": "Mud Crabs, Mangrove Brutes"},
	"fang": {"name": "Sharp Fang", "color": Color(0.95, 0.9, 0.8), "from": "Night Jackals, Marsh Toads"},
	"marrow": {"name": "Old Marrow", "color": Color(0.8, 0.75, 0.5), "from": "Bone Archers, Bloated Dead"},
	"silk": {"name": "River Silk", "color": Color(0.45, 0.7, 0.95), "from": "Drowned Spirits, River Witches"},
	"glow": {"name": "Aleya Glass", "color": Color(1.0, 0.92, 0.35), "from": "Aleya Lights, Marked Beasts"},
}

const MONSTER_PART = {"wretch": "silk", "crab": "hide", "spitter": "fang", "hound": "fang", "bloat": "marrow",
	"skeleton": "marrow", "brute": "hide", "acolyte": "silk", "wisp": "glow"}

# which affixes each part can put on an item
const IMBUE = {
	"hide": ["life", "armor", "regen"],
	"fang": ["inc_dmg", "crit", "leech"],
	"marrow": ["res_fire", "res_chaos", "str"],
	"silk": ["mana", "res_cold", "mregen"],
	"glow": ["inc_elem", "res_light", "speed"],
}

const TROPHIES = {
	"gorm": "Fish-Eater's Jaw", "leech": "Petni's Tress", "magistrate": "Headless One's Collar", "glutton": "Khokkosh Tusk",
	"osric": "Brahmadaitya's Thread", "thornmaw": "Sheora Heartwood", "vell": "Night Caller's Tongue", "maelor": "Rakkhosh Crown Shard",
}

# one item made from each boss. "weapon" is made in your class's weapon type.
const RELICS = {
	"gorm": {"name": "Jawbone Girdle", "slot": "belt", "type": "belt", "stats": {"life": 40, "str": 10, "regen": 3}, "parts": {"hide": 8}, "gold": 80},
	"leech": {"name": "Tress-Bound Ring", "slot": "ring", "type": "ring", "stats": {"leech": 2, "res_chaos": 20, "mana": 25}, "parts": {"fang": 10, "silk": 4}, "gold": 120},
	"magistrate": {"name": "Collar of the Headless", "slot": "amulet", "type": "amulet", "stats": {"crit": 10, "speed": 8, "res_light": 25}, "parts": {"fang": 10, "marrow": 6}, "gold": 180},
	"glutton": {"name": "Tuskguard Gauntlets", "slot": "gloves", "type": "gloves", "stats": {"add_dmg": 10, "inc_dmg": 20, "life": 25}, "parts": {"hide": 12, "marrow": 8}, "gold": 250},
	"osric": {"name": "Sacred Thread Wraps", "slot": "body", "type": "body", "stats": {"life": 80, "mana": 40, "res_chaos": 25, "res_fire": 20}, "parts": {"marrow": 14, "silk": 8}, "gold": 300},
	"thornmaw": {"name": "Heartwood Striders", "slot": "boots", "type": "boots", "stats": {"move": 25, "life": 45, "regen": 6, "res_light": 20}, "parts": {"hide": 16, "glow": 6}, "gold": 350},
	"vell": {"name": "Mask of the Night Call", "slot": "helm", "type": "helm", "stats": {"inc_elem": 35, "mana": 50, "res_cold": 30, "crit": 6}, "parts": {"silk": 18, "glow": 8}, "gold": 420},
	"maelor": {"name": "Kingsbane", "slot": "weapon", "type": "", "stats": {"inc_dmg": 110, "speed": 15, "crit": 10, "leech": 2}, "parts": {"hide": 10, "fang": 10, "marrow": 10, "silk": 10, "glow": 10}, "gold": 800},
}

static func part_name(id):
	if PARTS.has(id): return PARTS[id].name
	return TROPHIES.get(id, id)

static func cost_text(parts, gold, have):
	var out = []
	for id in parts:
		out.append("%s %d/%d" % [part_name(id), have.get(id, 0), parts[id]])
	out.append("%d gold" % gold)
	return ",  ".join(out)
