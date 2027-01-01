extends RefCounted
# Crafting: monster parts, boss trophies and what the village smith makes of them.

const PARTS = {
	"hide": {"name": "Tough Hide", "color": Color(0.75, 0.5, 0.35), "from": "Styx Crabs, Cyclops Thralls, Frost Trolls, Scarab Guardians, Pookas, Stone Golems"},
	"fang": {"name": "Sharp Fang", "color": Color(0.95, 0.9, 0.8), "from": "Hounds of Hades, Acheron Toads, Frost Wolves, Oathbreakers, Asps, Crows, Corpse Eagles"},
	"marrow": {"name": "Old Marrow", "color": Color(0.8, 0.75, 0.5), "from": "Bone Archers, Plague Dead, Seidr Witches, Jackal Priests, Mummies, Ash Draugr, Revenants"},
	"silk": {"name": "Spirit Silk", "color": Color(0.45, 0.7, 0.95), "from": "Restless Shades, Priestesses of Hecate, Draugr, Embalmers, Banshees, Hollow Druids"},
	"glow": {"name": "Wisp Glass", "color": Color(1.0, 0.92, 0.35), "from": "Hecate's Lamps, Marked Beasts, Gallows Wights, Ba Spirits, Storm Druids, Muspel Heralds"},
}

const MONSTER_PART = {"wretch": "silk", "crab": "hide", "spitter": "fang", "hound": "fang", "bloat": "marrow",
	"skeleton": "marrow", "brute": "hide", "acolyte": "silk", "wisp": "glow",
	"mamdo": "silk", "kite": "fang", "dacoit": "fang", "scarecrow": "hide", "haunt": "glow", "taxman": "marrow", "adder": "fang", "eel": "glow", "shellback": "hide", "drummer": "marrow", "mender": "silk", "rotcap": "marrow",
	"mist": "silk", "goat": "hide", "crow": "fang", "thunderer": "glow", "cairn": "hide", "hollow_monk": "silk", "ashling": "marrow", "keeper": "glow", "fetter": "hide", "vulture": "fang", "cinder": "silk", "scribe": "marrow",
	"cave_spider": "silk", "weaver": "silk", "frost_widow": "silk", "shore_scorpion": "fang", "tomb_scorpion": "fang", "marsh_serpent": "fang",
	"coil_seraph": "fang", "fjord_wyrm": "fang", "styx_ooze": "glow", "tar_ooze": "glow", "bog_jelly": "glow", "dream_jelly": "glow",
	"watcher": "glow", "doom_eye": "glow", "rune_eye": "glow", "bone_skull": "marrow", "pyre_skull": "marrow", "hel_wraith": "silk",
	"grave_wraith": "silk", "sand_wraith": "silk", "cairn_walker": "hide", "magma_golem": "hide", "gold_golem": "hide", "night_bat": "fang",
	"ember_bat": "fang", "grave_moth": "silk", "storm_moth": "silk", "kraken_arm": "hide", "root_maw": "hide", "dryad_husk": "hide",
	"burnt_ent": "hide", "rime_ent": "hide", "dung_beetle": "hide", "iron_beetle": "hide", "centipede": "fang", "bone_centipede": "fang",
	"bog_hydra": "fang", "ash_hydra": "fang", "flame_sprite": "glow", "corpse_candle": "glow", "frost_shard": "glow", "void_shard": "glow",
	"mimic_chest": "hide", "cursed_blade": "glow", "einherjar_blades": "glow", "lantern_shade": "glow", "grave_worm": "hide", "sand_worm": "hide",
	"ice_boar": "hide", "wild_boar": "hide", "white_stag": "hide", "dead_stag": "hide", "huginn": "fang", "crawling_hand": "marrow",
	"hex_totem": "marrow", "rune_totem": "marrow", "spore_walker": "silk", "myconid": "silk", "cinder_imp": "fang", "gloom_imp": "fang",
	"thorn_mantis": "fang", "pale_mantis": "fang", "bog_frog": "hide", "basilisk": "hide", "salamander": "hide", "cretan_bull": "hide",
	"draugr_bull": "hide", "soul_swarm": "glow", "plague_swarm": "glow", "hoplite": "marrow", "toxotes": "marrow", "lampade": "silk",
	"maenad": "silk", "hersir": "marrow", "berserk": "fang", "norn": "silk", "einherji": "marrow", "medjay": "marrow",
	"anubite": "silk", "heka": "silk", "fianna": "hide", "fomor": "hide", "redcap": "glow", "surtling": "marrow",
	"volva_dead": "silk", "hel_guard": "marrow", "nidhogg_kin": "marrow"}

# which affixes each part can put on an item
const IMBUE = {
	"hide": ["life", "armor", "regen"],
	"fang": ["inc_dmg", "crit", "leech"],
	"marrow": ["res_fire", "res_chaos", "str"],
	"silk": ["mana", "res_cold", "mregen"],
	"glow": ["inc_elem", "res_light", "speed"],
}

const TROPHIES = {
	"gorm": "Shore Tyrant's Claw", "leech": "Echidna's Scale", "magistrate": "Gate Hound's Collar", "glutton": "Cyclops Eye",
	"osric": "Strategos' Signet", "thornmaw": "Asterion's Horn", "vell": "Gorgon Serpent", "maelor": "Shard of Thanatos' Scythe",
	"mamdo": "Glamr's Grave Cloth", "gechho": "Gullveig's Burnt Braid", "overseer": "Jotun Heartice", "raghu": "Oathbreaker's Ring", "moni": "Wyrm Scale", "baghui": "Sun-Eater's Fang", "caller": "Norn's Thread", "zamindar": "Crown of Helheim", "karkat": "Khepri's Horn", "moulder": "Cobra Spore Pouch", "kalnagini": "Wadjet's Fang", "pearl": "Sobek's Tooth", "hawker": "Anubis' Scales", "andha": "Ferryman's Coin", "mani": "Serqet's Stinger", "kaalnaag": "Scale of Chaos", 
	"meghdanob": "Balor's Eyelid", "jatadhari": "Horned Lord's Tine", "bajpakhi": "Thunder Hawk's Talon", "kupi": "Crone's Last Wick", "shila": "Living Stone", "toad": "Rain Caller's Throat", "kapalik": "Crom's Skull Bowl", "jhor": "Feather of the Morrigan", "warden_gate": "Garm's Collar", "chita": "Pyre Queen's Ember", "shakun": "Corpse Eater's Quill", "jora": "Jotun's Twin Bead", "lekhok": "Judge's Rune Pen", "shikol": "Unbroken Link", "mashan": "Ash of Surtr", "first": "The First Arrow", 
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
	"mamdo": {"name": "Gravecloth Belt", "slot": "belt", "type": "belt", "stats": {"life": 70, "res_chaos": 25, "evade": 6}, "parts": {"silk": 10, "hide": 6}, "gold": 300},
	"gechho": {"name": "Thrice-Burned Ring", "slot": "ring", "type": "ring", "stats": {"inc_elem": 30, "dot": 25, "res_chaos": 20}, "parts": {"silk": 12, "glow": 6}, "gold": 350},
	"overseer": {"name": "Jotun's Grip", "slot": "gloves", "type": "gloves", "stats": {"speed": 14, "add_dmg": 14, "crit_multi": 30}, "parts": {"hide": 14, "fang": 10}, "gold": 420},
	"raghu": {"name": "Oathbreaker's Sash", "slot": "belt", "type": "belt", "stats": {"move": 10, "cdr": 8, "life": 55, "rarity": 30}, "parts": {"fang": 16, "silk": 6}, "gold": 450},
	"moni": {"name": "Dragonhoard Amulet", "slot": "amulet", "type": "amulet", "stats": {"rarity": 60, "inc_dmg": 35, "res_light": 30}, "parts": {"marrow": 16, "glow": 8}, "gold": 500},
	"baghui": {"name": "Sun-Eater Pelt", "slot": "body", "type": "body", "stats": {"life": 130, "crit": 8, "move": 6, "res_fire": 30}, "parts": {"hide": 20, "fang": 12}, "gold": 600},
	"caller": {"name": "Hood of the Norn", "slot": "helm", "type": "helm", "stats": {"mana": 90, "inc_elem": 35, "cdr": 10, "res_cold": 30}, "parts": {"silk": 20, "glow": 12}, "gold": 650},
	"zamindar": {"name": "Seal of Helheim", "slot": "ring", "type": "ring", "stats": {"leech": 3, "life": 90, "inc_dmg": 45, "res_fire": 25}, "parts": {"marrow": 20, "silk": 14, "fang": 14}, "gold": 900},
	"karkat": {"name": "Carapace Shield", "slot": "shield", "type": "shield", "stats": {"block": 22, "life": 100, "armor": 120, "res_cold": 30}, "parts": {"hide": 24, "silk": 10}, "gold": 900},
	"moulder": {"name": "Mouldbound Boots", "slot": "boots", "type": "boots", "stats": {"move": 28, "life": 90, "res_chaos": 35, "dot": 30}, "parts": {"marrow": 22, "hide": 10}, "gold": 950},
	"kalnagini": {"name": "Wadjet's Kiss", "slot": "amulet", "type": "amulet", "stats": {"dot": 45, "poison": 25, "crit": 8, "res_chaos": 25}, "parts": {"fang": 24, "glow": 10}, "gold": 1000},
	"pearl": {"name": "Pearl of the Deep", "slot": "ring", "type": "ring", "stats": {"mana": 100, "mregen": 8, "inc_elem": 40, "cdr": 8}, "parts": {"silk": 26, "glow": 14}, "gold": 1100},
	"hawker": {"name": "Marrow Wraps", "slot": "gloves", "type": "gloves", "stats": {"add_dmg": 26, "leech": 3, "speed": 10, "life": 60}, "parts": {"marrow": 26, "fang": 12}, "gold": 1200},
	"andha": {"name": "Ferryman's Hood", "slot": "helm", "type": "helm", "stats": {"life": 120, "armor": 80, "less_taken": 8, "res_light": 35}, "parts": {"hide": 24, "glow": 16}, "gold": 1300},
	"mani": {"name": "Jewel-Lit Focus", "slot": "focus", "type": "focus", "stats": {"inc_elem": 70, "mana": 80, "crit": 10, "speed": 10}, "parts": {"glow": 30, "silk": 16}, "gold": 1500},
	"kaalnaag": {"name": "Scaleplate of Apophis", "slot": "body", "type": "body", "stats": {"life": 200, "less_taken": 10, "res_fire": 30, "res_cold": 30, "res_light": 30, "res_chaos": 30}, "parts": {"hide": 30, "fang": 20, "marrow": 20, "silk": 20, "glow": 20}, "gold": 2500},
	"meghdanob": {"name": "Cloudfist Gauntlets", "slot": "gloves", "type": "gloves", "stats": {"add_dmg": 36, "inc_dmg": 30, "life": 90, "res_cold": 35}, "parts": {"silk": 20, "hide": 14}, "gold": 1600},
	"jatadhari": {"name": "Antlerbound Sash", "slot": "belt", "type": "belt", "stats": {"life": 180, "regen": 14, "less_taken": 6, "res_chaos": 35}, "parts": {"hide": 24, "silk": 14}, "gold": 1700},
	"bajpakhi": {"name": "Talonstring Amulet", "slot": "amulet", "type": "amulet", "stats": {"crit": 14, "crit_multi": 50, "speed": 12, "res_light": 40}, "parts": {"fang": 28, "glow": 14}, "gold": 1800},
	"kupi": {"name": "Ever-Lit Focus", "slot": "offhand", "type": "focus", "stats": {"inc_elem": 110, "mana": 140, "cdr": 12, "mregen": 8}, "parts": {"glow": 34, "silk": 20}, "gold": 2000},
	"shila": {"name": "Cliffplate", "slot": "body", "type": "body", "stats": {"life": 240, "armor": 220, "block": 10, "less_taken": 8}, "parts": {"hide": 40, "marrow": 16}, "gold": 2200},
	"toad": {"name": "Rainstep Boots", "slot": "boots", "type": "boots", "stats": {"move": 32, "life": 150, "evade": 10, "res_fire": 40}, "parts": {"silk": 34, "hide": 18}, "gold": 2300},
	"kapalik": {"name": "Skullbowl Ring", "slot": "ring", "type": "ring", "stats": {"leech": 4, "inc_dmg": 70, "dot": 35, "life": 100}, "parts": {"marrow": 30, "fang": 20}, "gold": 2500},
	"jhor": {"name": "Stormeye Diadem", "slot": "helm", "type": "helm", "stats": {"inc_elem": 90, "speed": 16, "mana": 120, "res_light": 40, "life": 100}, "parts": {"glow": 40, "silk": 30, "fang": 20}, "gold": 3000},
	"warden_gate": {"name": "Gatewarden Bulwark", "slot": "offhand", "type": "shield", "stats": {"block": 25, "life": 200, "armor": 200, "less_taken": 8}, "parts": {"hide": 44, "marrow": 20}, "gold": 3000},
	"chita": {"name": "Emberheart Amulet", "slot": "amulet", "type": "amulet", "stats": {"inc_elem": 100, "explode": 8, "res_fire": 40, "life": 120}, "parts": {"silk": 36, "glow": 24}, "gold": 3200},
	"shakun": {"name": "Carrionfeather Cloak", "slot": "body", "type": "body", "stats": {"life": 200, "evade": 18, "move": 14, "res_chaos": 45}, "parts": {"fang": 40, "silk": 24}, "gold": 3400},
	"jora": {"name": "Twinbead Ring", "slot": "ring", "type": "ring", "stats": {"proj_add": 1, "inc_dmg": 50, "inc_elem": 50, "cdr": 10}, "parts": {"marrow": 40, "glow": 20}, "gold": 3600},
	"lekhok": {"name": "Runepen Wraps", "slot": "gloves", "type": "gloves", "stats": {"crit": 16, "crit_multi": 60, "speed": 14, "add_dmg": 30}, "parts": {"marrow": 40, "silk": 26}, "gold": 3800},
	"shikol": {"name": "Chainbound Girdle", "slot": "belt", "type": "belt", "stats": {"life": 260, "str": 50, "less_taken": 9, "inc_dmg": 40}, "parts": {"hide": 50, "fang": 26}, "gold": 4000},
	"mashan": {"name": "Ashwalker Treads", "slot": "boots", "type": "boots", "stats": {"move": 35, "dodge_cdr": 20, "life": 180, "res_chaos": 40}, "parts": {"silk": 44, "glow": 30}, "gold": 4500},
	"first": {"name": "Lifehunt", "slot": "weapon", "type": "", "stats": {"inc_dmg": 240, "speed": 20, "crit": 18, "crit_multi": 60, "leech": 4}, "parts": {"hide": 50, "fang": 50, "marrow": 50, "silk": 50, "glow": 50}, "gold": 8000},
}

static func part_name(id):
	if id == "moon": return "Moonsilver"
	if PARTS.has(id): return PARTS[id].name
	return TROPHIES.get(id, id)

static func cost_text(parts, gold, have):
	var out = []
	for id in parts:
		out.append("%s %d/%d" % [part_name(id), have.get(id, 0), parts[id]])
	out.append("%d gold" % gold)
	return ",  ".join(out)
