extends RefCounted
# Crafting: monster parts, boss trophies and what the village smith makes of them.

const PARTS = {
	"hide": {"name": "Tough Hide", "color": Color(0.75, 0.5, 0.35), "from": "Mud Crabs, Mangrove Brutes, Scarecrows, Shellbacks"},
	"fang": {"name": "Sharp Fang", "color": Color(0.95, 0.9, 0.8), "from": "Night Jackals, Marsh Toads, Kites, Dacoits, Adders"},
	"marrow": {"name": "Old Marrow", "color": Color(0.8, 0.75, 0.5), "from": "Bone Archers, Bloated Dead, Tax Wraiths, Drummers, Rot Caps"},
	"silk": {"name": "River Silk", "color": Color(0.45, 0.7, 0.95), "from": "Drowned Spirits, River Witches, Grave Ghosts, Menders"},
	"glow": {"name": "Aleya Glass", "color": Color(1.0, 0.92, 0.35), "from": "Aleya Lights, Marked Beasts, Tree Haunts, Lamp Eels"},
}

const MONSTER_PART = {"wretch": "silk", "crab": "hide", "spitter": "fang", "hound": "fang", "bloat": "marrow",
	"skeleton": "marrow", "brute": "hide", "acolyte": "silk", "wisp": "glow",
	"mamdo": "silk", "kite": "fang", "dacoit": "fang", "scarecrow": "hide", "haunt": "glow", "taxman": "marrow", "adder": "fang", "eel": "glow", "shellback": "hide", "drummer": "marrow", "mender": "silk", "rotcap": "marrow"}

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
	"mamdo": "Grave Walker's Shroud", "gechho": "Hanging Wife's Braid", "overseer": "Overseer's Whip", "raghu": "Dacoit King's Sash", "moni": "Jokkho's Lock", "baghui": "Man-Tiger's Claw", "caller": "Echo Stone", "zamindar": "Landlord's Seal", "karkat": "Crab Mother's Claw", "moulder": "Witch's Spore Pouch", "kalnagini": "Night Serpent's Fang", "pearl": "Flawless Pearl", "hawker": "Merchant's Scales", "andha": "Ferryman's Coin", "mani": "Hood Jewel", "kaalnaag": "Thousandth Scale", 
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
	"mamdo": {"name": "Shroudcloth Belt", "slot": "belt", "type": "belt", "stats": {"life": 70, "res_chaos": 25, "evade": 6}, "parts": {"silk": 10, "hide": 6}, "gold": 300},
	"gechho": {"name": "Braidknot Ring", "slot": "ring", "type": "ring", "stats": {"inc_elem": 30, "dot": 25, "res_chaos": 20}, "parts": {"silk": 12, "glow": 6}, "gold": 350},
	"overseer": {"name": "Overseer's Grip", "slot": "gloves", "type": "gloves", "stats": {"speed": 14, "add_dmg": 14, "crit_multi": 30}, "parts": {"hide": 14, "fang": 10}, "gold": 420},
	"raghu": {"name": "Night Raider's Sash", "slot": "belt", "type": "belt", "stats": {"move": 10, "cdr": 8, "life": 55, "rarity": 30}, "parts": {"fang": 16, "silk": 6}, "gold": 450},
	"moni": {"name": "Seven-Jar Amulet", "slot": "amulet", "type": "amulet", "stats": {"rarity": 60, "inc_dmg": 35, "res_light": 30}, "parts": {"marrow": 16, "glow": 8}, "gold": 500},
	"baghui": {"name": "Tigerhide Coat", "slot": "body", "type": "body", "stats": {"life": 130, "crit": 8, "move": 6, "res_fire": 30}, "parts": {"hide": 20, "fang": 12}, "gold": 600},
	"caller": {"name": "Hood of Voices", "slot": "helm", "type": "helm", "stats": {"mana": 90, "inc_elem": 35, "cdr": 10, "res_cold": 30}, "parts": {"silk": 20, "glow": 12}, "gold": 650},
	"zamindar": {"name": "Seal of the Haveli", "slot": "ring", "type": "ring", "stats": {"leech": 3, "life": 90, "inc_dmg": 45, "res_fire": 25}, "parts": {"marrow": 20, "silk": 14, "fang": 14}, "gold": 900},
	"karkat": {"name": "Carapace Shield", "slot": "shield", "type": "shield", "stats": {"block": 22, "life": 100, "armor": 120, "res_cold": 30}, "parts": {"hide": 24, "silk": 10}, "gold": 900},
	"moulder": {"name": "Mouldbound Boots", "slot": "boots", "type": "boots", "stats": {"move": 28, "life": 90, "res_chaos": 35, "dot": 30}, "parts": {"marrow": 22, "hide": 10}, "gold": 950},
	"kalnagini": {"name": "Kalnagini's Kiss", "slot": "amulet", "type": "amulet", "stats": {"dot": 45, "poison": 25, "crit": 8, "res_chaos": 25}, "parts": {"fang": 24, "glow": 10}, "gold": 1000},
	"pearl": {"name": "Pearl of Patal", "slot": "ring", "type": "ring", "stats": {"mana": 100, "mregen": 8, "inc_elem": 40, "cdr": 8}, "parts": {"silk": 26, "glow": 14}, "gold": 1100},
	"hawker": {"name": "Marrow Wraps", "slot": "gloves", "type": "gloves", "stats": {"add_dmg": 26, "leech": 3, "speed": 10, "life": 60}, "parts": {"marrow": 26, "fang": 12}, "gold": 1200},
	"andha": {"name": "Ferryman's Hood", "slot": "helm", "type": "helm", "stats": {"life": 120, "armor": 80, "less_taken": 8, "res_light": 35}, "parts": {"hide": 24, "glow": 16}, "gold": 1300},
	"mani": {"name": "Jewel-Lit Focus", "slot": "focus", "type": "focus", "stats": {"inc_elem": 70, "mana": 80, "crit": 10, "speed": 10}, "parts": {"glow": 30, "silk": 16}, "gold": 1500},
	"kaalnaag": {"name": "Scaleplate of Kaal", "slot": "body", "type": "body", "stats": {"life": 200, "less_taken": 10, "res_fire": 30, "res_cold": 30, "res_light": 30, "res_chaos": 30}, "parts": {"hide": 30, "fang": 20, "marrow": 20, "silk": 20, "glow": 20}, "gold": 2500},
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
