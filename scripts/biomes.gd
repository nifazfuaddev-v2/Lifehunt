extends RefCounted
# Every area's own look and shape.
#
# shape: how its regions are arranged    grid, ring, spiral, snake, star, lanes
# room:  how a region is cut             blob, plain, plaza, octagon, isle
# out:   what surrounds the ground       rock, stone, moss, ash, log (walls) | sea, lava, abyss | grove
# ground: [pattern, texture, colour, second colour, accent, accent glow]
# light: [ambient, energy, sun colour, sun energy]
# big:   things that stand about and block: [kind, colour, second colour, clusters, radius]
# small: ground cover: [kind, colour, how thick]
# wall:  what a grove is made of: [kind, colour, second colour]

const MOTTLE = 0
const CRACK = 1
const SLABS = 2
const RIPPLE = 3
const VEINS = 4
const MEADOW = 5
const HEX = 6
const PLANKS = 7
const ICE = 8
const POOLS = 9
const RINGS = 10
const CHECK = 11

static func _b(shape, room, out, ground, light, air, dress, big, small, wall = []) -> Dictionary:
	return {"shape": shape, "room": room, "out": out, "ground": ground, "light": light, "air": air, "dress": dress, "big": big, "small": small, "wall": wall}

static var cache := {}

static func of(id: String) -> Dictionary:
	if cache.is_empty(): _fill()
	return cache.get(id, {})

static func _fill():
	cache = {
	# ---- act 1: the Greek underworld ----
	"saltshore": _b("lanes", "blob", "sea", [RIPPLE, "earth", "bcb28e", "9c8a66", "f4efdc", 0.0], ["9fc4dc", 1.7, "fff0d0", 2.4], "", "shore",
		[["coral", "c9665a", "e8a48a", 10, 0.7], ["basalt", "4d5a66", "6d7c88", 6, 1.0]], [["pebble", "efe8d8", 0.2], ["shard", "8fd8d0", 0.06]]),
	"reedmire": _b("grid", "blob", "grove", [POOLS, "earth", "3f5230", "56663a", "1f6a60", 0.15], ["7fb08a", 1.7, "d8f0b0", 1.8], "firefly", "rot",
		[["willow", "4a3a2c", "6f8f3a", 14, 0.7]], [["reed", "93a84a", 0.34], ["fern", "4f7a34", 0.16]], ["willow", "3c3024", "587030"]),
	"gallows": _b("snake", "blob", "ash", [CRACK, "rock", "6a4a3a", "452e28", "ff7a28", 0.9], ["c08068", 1.6, "ffb080", 2.0], "ember", "ashfort",
		[["stake", "3a2a20", "d8ccb0", 16, 0.4], ["deadtree", "241a16", "241a16", 8, 0.6]], [["skull", "cfc4a8", 0.07], ["pebble", "3a2c28", 0.2]]),
	"cellar": _b("star", "octagon", "abyss", [HEX, "rock", "4a5868", "333e4c", "78b8ff", 0.4], ["6088c8", 1.9, "a8c8ff", 1.8], "mist", "cave",
		[["crystal", "4aa8ff", "9ad8ff", 14, 0.7], ["basalt", "333c48", "4a5666", 8, 0.9]], [["shard", "6ac0ff", 0.12], ["pebble", "596a7c", 0.2]]),
	"barrows": _b("grid", "plain", "grove", [MEADOW, "earth", "8a8660", "6c6a4c", "cfc8a8", 0.0], ["a8b0b8", 1.8, "e0e4f0", 2.0], "mist", "moor",
		[["tomb", "8c8a84", "5c5a56", 16, 0.8], ["monolith", "77766e", "8ad0ff", 5, 0.6]], [["grass", "b0a868", 0.4], ["skull", "d8d0bc", 0.03]], ["deadtree", "5a5248", "5a5248"]),
	"thornwood": _b("spiral", "octagon", "moss", [SLABS, "flag", "7d7a5c", "5f6046", "3f6a28", 0.0], ["80a878", 1.7, "f0e8b8", 2.2], "leaf", "moor",
		[["thorn", "3c4a22", "a83838", 16, 0.7], ["pillar", "a8a080", "6c7a40", 6, 0.6]], [["fern", "4a7a2c", 0.2], ["leaf", "8a9a3c", 0.25]]),
	"chapel": _b("star", "octagon", "sea", [CHECK, "flag", "5a4c82", "322a50", "c088ff", 0.5], ["8870d0", 2.0, "d8c0ff", 1.8], "spark", "abbey",
		[["lantern", "2c2638", "c070ff", 12, 0.4], ["pillar", "b8b0d0", "7058a0", 10, 0.6]], [["candle", "e8d8a0", 0.05], ["flower", "b878ff", 0.14]]),
	"keep": _b("lanes", "plaza", "abyss", [CHECK, "flag", "2a2630", "4a1420", "ff3040", 0.35], ["a06878", 2.0, "ffb0a8", 2.2], "ember", "candle",
		[["pillar", "38303c", "b82838", 16, 0.7], ["obsidian", "1c1620", "ff4050", 6, 0.9]], [["candle", "d8b878", 0.06], ["skull", "b8a890", 0.03]]),
	# ---- act 2: the Norse north ----
	"redroad": _b("snake", "blob", "sea", [ICE, "snow", "c6d2e2", "8caace", "ffffff", 0.0], ["a8c8f0", 1.5, "fff4e0", 2.3], "snow", "wild",
		[["ice", "a8d8ff", "e8f8ff", 14, 0.8], ["pine", "2c4a40", "e8f0f8", 12, 0.6]], [["mound", "f0f6ff", 0.16], ["pebble", "8898ac", 0.08]]),
	"indigo": _b("grid", "plain", "grove", [MOTTLE, "snow", "c4cce8", "8a92c4", "e8ecff", 0.0], ["8890d0", 1.8, "d0d8ff", 2.0], "snow", "wild",
		[["monolith", "585c78", "80a0ff", 14, 0.6], ["ice", "8090d8", "c8d0ff", 5, 0.7]], [["grass", "d8d0a8", 0.3], ["mound", "e0e8ff", 0.1]], ["pine", "222c40", "b8c4e0"]),
	"works": _b("lanes", "plaza", "log", [PLANKS, "earth", "8a6038", "6a4628", "2a1a10", 0.0], ["c89868", 1.6, "ffd8a0", 2.2], "", "hall",
		[["pillar", "5a3a24", "c89048", 14, 0.6], ["lantern", "3a2a1c", "ffa030", 8, 0.4]], [["pebble", "5c4430", 0.12], ["leaf", "c8a860", 0.1]]),
	"hollow": _b("ring", "isle", "abyss", [MOTTLE, "earth", "6a5a48", "4a3c30", "a8946c", 0.0], ["98805c", 1.7, "ffd090", 2.0], "sand", "cave",
		[["root", "4a3524", "6c5030", 14, 0.7], ["bone", "d8ccb0", "a89878", 8, 0.8]], [["skull", "d8ccb0", 0.08], ["pebble", "7c6a54", 0.2]]),
	"court": _b("star", "plaza", "lava", [SLABS, "flag", "a88838", "6c5420", "ffd860", 0.6], ["d8b060", 1.7, "fff0b0", 2.4], "spark", "vault",
		[["pillar", "c89c38", "fff0a0", 14, 0.7], ["crystal", "ffb820", "fff080", 8, 0.7]], [["shard", "ffd040", 0.16], ["pebble", "e8c050", 0.22]]),
	"shal": _b("grid", "blob", "grove", [MEADOW, "earth", "31424a", "243038", "5a8890", 0.0], ["5880a8", 2.0, "b8e0ff", 2.2], "firefly", "wild",
		[["pine", "1c3438", "4a7078", 18, 0.7], ["basalt", "2a3038", "505a68", 6, 1.0]], [["fern", "2c5c58", 0.28], ["shroom", "60e0e8", 0.04]], ["pine", "14242c", "2c4850"]),
	"well": _b("ring", "octagon", "sea", [RINGS, "flag", "8c98bc", "626c94", "70d8ff", 0.35], ["80a0e0", 1.7, "d0e4ff", 2.0], "snow", "wild",
		[["monolith", "68708c", "60d0ff", 16, 0.6], ["leafy", "5a5060", "dce8ff", 5, 0.8]], [["mound", "e8f0ff", 0.08], ["flower", "90e8ff", 0.14]]),
	"haveli": _b("snake", "plaza", "abyss", [HEX, "flag", "3c5c60", "243c44", "40ffc8", 0.5], ["48a8a0", 2.0, "b0ffe8", 1.9], "mist", "crypt",
		[["bone", "c8d8d0", "607870", 14, 0.8], ["lantern", "1c2c30", "40ffc0", 10, 0.4]], [["skull", "a8c0b8", 0.08], ["tendril", "3a7a6a", 0.14]]),
	# ---- act 3: Egypt ----
	"sinkhole": _b("spiral", "blob", "abyss", [RIPPLE, "earth", "3c4650", "23282e", "c8a050", 0.0], ["a89070", 1.7, "ffe0a0", 2.3], "sand", "dunes",
		[["obsidian", "181c22", "d8a840", 14, 0.8], ["basalt", "2c3038", "4c525c", 8, 1.0]], [["pebble", "1c2026", 0.24], ["shard", "c8a048", 0.05]]),
	"roots": _b("grid", "blob", "grove", [VEINS, "earth", "4c3c48", "33283a", "b8f050", 0.5], ["a878c0", 1.8, "d8ffa0", 1.7], "spark", "rot",
		[["mushroom", "d8c8b8", "c04878", 14, 0.8], ["root", "3c2c34", "5c4450", 7, 0.7]], [["shroom", "d070ff", 0.14], ["tendril", "7a9a40", 0.18]], ["mushroom", "a89898", "6c2c60"]),
	"steps": _b("lanes", "octagon", "sea", [SLABS, "flag", "a48a5c", "8c7448", "3c9878", 0.0], ["c8b088", 1.5, "fff0c8", 2.5], "leaf", "temple",
		[["pillar", "d8c090", "2c8c70", 14, 0.7], ["palm", "6c5030", "3c8c38", 12, 0.6]], [["fern", "5c9c38", 0.16], ["flower", "ff8858", 0.08]]),
	"grotto": _b("ring", "isle", "sea", [HEX, "flag", "5c8c98", "3c6470", "ffe080", 0.7], ["60c0c8", 1.9, "fff4b0", 2.2], "bubble", "vault",
		[["coral", "e87898", "ffc0d0", 16, 0.7], ["crystal", "40e0c8", "b0fff0", 8, 0.7]], [["shard", "ffd860", 0.18], ["pebble", "e8e0c8", 0.14]]),
	"market": _b("grid", "plaza", "stone", [CRACK, "earth", "98805a", "7e6442", "4c3820", 0.0], ["c8a888", 1.5, "ffd8a0", 2.6], "sand", "necro",
		[["tomb", "c8aa78", "8c7048", 18, 0.8], ["stake", "6c5030", "e8dcc0", 8, 0.4]], [["skull", "e8dcc0", 0.09], ["pebble", "a88c60", 0.16]]),
	"ferry": _b("snake", "isle", "sea", [PLANKS, "earth", "3c3a58", "282840", "90b0ff", 0.2], ["6068b8", 2.1, "c0c8ff", 2.0], "firefly", "nile",
		[["lantern", "282838", "ffd070", 16, 0.4], ["willow", "2a2438", "4860a0", 8, 0.7]], [["reed", "6878b0", 0.22], ["flower", "e0d0ff", 0.07]]),
	"sanctum": _b("star", "octagon", "moss", [RINGS, "flag", "3c7460", "24483c", "60ffa0", 0.3], ["50c090", 1.8, "c8ffd8", 1.9], "spark", "temple",
		[["pillar", "5c9880", "40ff98", 14, 0.7], ["root", "2c4828", "508038", 8, 0.7]], [["tendril", "48b860", 0.24], ["shroom", "80ff90", 0.05]]),
	"throne": _b("ring", "plaza", "abyss", [VEINS, "rock", "241c34", "140f22", "c050ff", 0.7], ["7858c8", 2.4, "d8a8ff", 2.2], "spark", "runehall",
		[["obsidian", "1a1028", "c850ff", 18, 0.8], ["crystal", "8830e0", "e090ff", 8, 0.7]], [["shard", "b858ff", 0.14], ["skull", "9888a8", 0.03]]),
	# ---- act 4: the Celtic hills ----
	"cloudfoot": _b("grid", "plain", "grove", [MEADOW, "earth", "6c9448", "50743a", "e8e8c0", 0.0], ["b0c8d8", 1.7, "f8f8e0", 2.3], "mist", "moor",
		[["monolith", "8c908c", "a0ffc0", 10, 0.6], ["leafy", "5c4430", "88b850", 10, 0.9]], [["grass", "98c458", 0.55], ["flower", "f8f8f0", 0.1]], ["leafy", "4c3c2c", "5c8c40"]),
	"terraces": _b("lanes", "blob", "grove", [MEADOW, "earth", "7c6c34", "5c4c28", "d87830", 0.0], ["d0a878", 1.6, "ffd090", 2.5], "leaf", "moor",
		[["leafy", "4c3424", "d86820", 16, 0.9], ["thorn", "3c2c1c", "d8a830", 8, 0.7]], [["leaf", "e87828", 0.3], ["grass", "c0982c", 0.3]], ["leafy", "3c2818", "a83c18"]),
	"monastery": _b("star", "plaza", "stone", [SLABS, "flag", "7e8276", "70786c", "4c7c38", 0.0], ["a0b0c0", 1.6, "e8f0ff", 2.2], "rain", "abbey",
		[["arch", "a0a498", "68786c", 12, 1.0], ["tomb", "8c9088", "5c6058", 10, 0.8]], [["grass", "60903c", 0.22], ["fern", "487c30", 0.1]]),
	"lamphall": _b("grid", "octagon", "log", [CHECK, "flag", "6c4c2c", "3c2818", "ffb040", 0.3], ["e0a050", 1.5, "ffd080", 1.8], "spark", "candle",
		[["lantern", "3c2c18", "ffc040", 20, 0.4], ["pillar", "5c4020", "ffb838", 8, 0.6]], [["candle", "f0dca0", 0.22], ["leaf", "a87830", 0.08]]),
	"gorge": _b("snake", "blob", "abyss", [CRACK, "rock", "586478", "404a5c", "b8e0ff", 0.25], ["7898d0", 1.8, "d8e8ff", 2.2], "rain", "moor",
		[["basalt", "3c4454", "687490", 16, 1.1], ["deadtree", "2c3038", "2c3038", 8, 0.6]], [["pebble", "7c88a0", 0.28], ["grass", "5c7c78", 0.15]]),
	"peaks": _b("spiral", "isle", "abyss", [MOTTLE, "rock", "879898", "5c696f", "e0f0f0", 0.0], ["a8c0d0", 1.6, "f0f8ff", 2.4], "rain", "moor",
		[["basalt", "5c6870", "98a8b0", 12, 1.1], ["pine", "38544c", "b0c8c0", 10, 0.6]], [["grass", "90a890", 0.18], ["pebble", "c0ccd0", 0.2]]),
	"shrine": _b("ring", "plain", "grove", [RINGS, "earth", "74604c", "544438", "ff5838", 0.35], ["b07878", 1.7, "ffb098", 2.1], "firefly", "circle",
		[["monolith", "54504c", "ff5030", 22, 0.6], ["stake", "3c2c20", "d8ccb0", 6, 0.4]], [["grass", "a89c58", 0.3], ["flower", "d83830", 0.16]], ["deadtree", "30241c", "30241c"]),
	"summit": _b("spiral", "octagon", "abyss", [VEINS, "rock", "3c4464", "282e48", "90d0ff", 0.55], ["7080e0", 2.4, "d0e0ff", 2.6], "rain", "moor",
		[["obsidian", "1c2440", "80c8ff", 12, 0.8], ["monolith", "444c6c", "c0f0ff", 12, 0.6]], [["shard", "a0e0ff", 0.12], ["pebble", "525c80", 0.18]]),
	# ---- act 5: Ragnarok ----
	"ashgate": _b("lanes", "plaza", "lava", [SLABS, "flag", "5c5450", "3a3432", "ff6820", 0.5], ["c08870", 1.8, "ffc8a0", 2.4], "ash", "ashfort",
		[["basalt", "241e1c", "44383a", 12, 1.1], ["stake", "241a14", "c8bca0", 12, 0.4]], [["pebble", "2a2220", 0.24], ["shard", "ff7020", 0.05]]),
	"pyres": _b("grid", "plain", "ash", [CRACK, "earth", "7c3c24", "54281c", "ffa030", 0.6], ["e07848", 1.7, "ffb060", 2.2], "ember", "ash",
		[["deadtree", "180e0a", "180e0a", 18, 0.6], ["stake", "2a1810", "e0d0b0", 10, 0.4]], [["skull", "d8c8a8", 0.1], ["grass", "3c2018", 0.25]]),
	"river": _b("snake", "blob", "lava", [MOTTLE, "earth", "938f8c", "676361", "3c3836", 0.0], ["c8c0c0", 1.5, "fff0e8", 2.2], "ash", "ash",
		[["deadtree", "6c6866", "6c6866", 14, 0.6], ["bone", "d0ccc4", "908c88", 10, 0.8]], [["mound", "c8c4c0", 0.2], ["pebble", "5c5856", 0.14]]),
	"ossuary": _b("star", "octagon", "abyss", [HEX, "flag", "a89c80", "7e745c", "5c4c38", 0.0], ["d0bc98", 1.4, "fff0c8", 2.2], "mist", "bonehall",
		[["bone", "ece2c8", "b0a488", 20, 0.8], ["pillar", "c8bc9c", "6c5c44", 8, 0.6]], [["skull", "f0e8d0", 0.28], ["candle", "f0d890", 0.04]]),
	"court5": _b("ring", "plaza", "sea", [RINGS, "flag", "4c3868", "2c2044", "ff60e0", 0.55], ["b070d8", 2.1, "f0c0ff", 2.0], "spark", "runehall",
		[["monolith", "2c2040", "ff70f0", 18, 0.6], ["arch", "584878", "c050d0", 8, 1.0]], [["candle", "e0b0ff", 0.08], ["shard", "e060ff", 0.08]]),
	"chains": _b("spiral", "isle", "abyss", [CRACK, "rock", "6c7078", "484c56", "ff5830", 0.4], ["a8a0b0", 1.9, "ffd0b8", 2.2], "ash", "ash",
		[["chain", "2c2c34", "8c8c98", 18, 0.6], ["basalt", "383840", "585864", 8, 1.0]], [["pebble", "54545e", 0.3], ["skull", "b8b0a8", 0.04]]),
	"ghat": _b("lanes", "isle", "lava", [RIPPLE, "earth", "3c2c30", "241a20", "ff8840", 0.0], ["d87860", 2.0, "ffb880", 2.3], "ember", "shore",
		[["bone", "c8b898", "6c5c48", 12, 0.8], ["obsidian", "1c1014", "ff6030", 10, 0.8]], [["pebble", "1c1418", 0.3], ["skull", "c8b898", 0.06]]),
	"last": _b("star", "plain", "lava", [VEINS, "rock", "2c1420", "160a12", "ff2848", 0.7], ["c04870", 2.4, "ffa0b0", 2.4], "ember", "ash",
		[["obsidian", "180810", "ff2040", 16, 0.8], ["thorn", "20080c", "ff4050", 10, 0.7], ["chain", "241c24", "a06070", 6, 0.6]], [["skull", "c0a8a8", 0.08], ["shard", "ff3050", 0.1]]),
	}
