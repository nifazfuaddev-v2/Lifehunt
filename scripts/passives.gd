extends RefCounted
# The passive tree: one tree for everyone. Each class starts in its own sector
# and takes one node per level. To change a node, edit SECTORS; the shape of a
# sector is LAYOUT, shared by all six.

const ORDER = ["reaver", "brawler", "strider", "shade", "arcanist", "warden"]  # clockwise from the top

# name in sector: [distance from the middle, degrees off the sector's centre line]
const LAYOUT = {
	"start": [105, 0], "p1": [170, 0], "p2": [240, 0], "p3": [312, 0],
	"a1": [198, -14], "a2": [250, -19], "a3": [306, -17], "an": [282, -8],
	"b1": [264, 13], "b2": [322, 19], "b3": [374, 14], "bn": [346, 6],
	"c1": [384, 0], "c2": [444, -8], "c3": [444, 8], "cn1": [504, -13], "cn2": [504, 13], "key": [552, 0],
	"i1": [146, 21], "i2": [146, 39], "o1": [432, 21], "o2": [446, 30], "o3": [458, 40],
}
# links inside a sector; "+x" means node x of the next sector clockwise
const LINKS = [["start", "p1"], ["p1", "p2"], ["p2", "p3"], ["p1", "a1"], ["a1", "a2"], ["a2", "a3"], ["a3", "an"], ["an", "p3"],
	["p2", "b1"], ["b1", "b2"], ["b2", "b3"], ["b3", "bn"], ["bn", "p3"], ["p3", "c1"], ["c1", "c2"], ["c1", "c3"], ["c2", "cn1"], ["c3", "cn2"],
	["cn1", "key"], ["cn2", "key"], ["p1", "i1"], ["i1", "i2"], ["i2", "+p1"], ["b3", "o1"], ["o1", "o2"], ["o2", "o3"], ["o3", "+cn1"]]
const NOTABLE = ["an", "bn", "cn1", "cn2", "o2"]
const KEYSTONE = ["key"]

# Per class: p/a/b/c/i/o are the stats of the small nodes in that group (in
# order); the rest are [name, stats].
const SECTORS = {
	"reaver": {
		"p": [{"str": 8}, {"life_pct": 4}, {"dmg_phys": 10}],
		"a": [{"life_pct": 4}, {"armor_pct": 8}, {"regen": 2}], "an": ["Scarred Hide", {"armor_pct": 30, "life_pct": 8}],
		"b": [{"dmg_phys": 10}, {"str": 8}, {"area": 6}], "bn": ["Breaker of Earth", {"area": 15, "dmg_phys": 20}],
		"c": [{"low_life": 10}, {"leech": 1}, {"boss_more": 8}],
		"cn1": ["Red Thirst", {"leech": 3, "low_life": 25}], "cn2": ["Headsman", {"dmg_more": 15, "cull": 6}],
		"key": ["Titan's Oath", {"dmg_more": 30, "life_pct": 15, "speed": -10}],
		"i": [{"str": 8}, {"res_all": 4}],
		"o": [{"buff_dur": 10}, {"cdr": 5}], "o2": ["War Drum", {"buff_power": 20, "buff_dur": 25}]},
	"brawler": {
		"p": [{"speed": 4}, {"life_pct": 4}, {"inc_dmg": 10}],
		"a": [{"move": 3}, {"evade": 4}, {"mregen": 2}], "an": ["Flowing Water", {"move": 10, "speed": 8}],
		"b": [{"inc_dmg": 10}, {"crit": 2}, {"dmg_phys": 10}], "bn": ["Iron Fist", {"dmg_more": 12, "crit": 4}],
		"c": [{"kill_heal": 1}, {"chill": 12}, {"shock": 12}],
		"cn1": ["Feast", {"kill_heal": 3, "life_pct": 12}], "cn2": ["Thunder Palm", {"shock": 25, "storm": 0.4}],
		"key": ["Endless Flow", {"speed": 30, "move": 10, "life_pct": -12}],
		"i": [{"dex": 8}, {"life_pct": 3}],
		"o": [{"area": 6}, {"speed": 3}], "o2": ["Echo Strike", {"aftershock": 1, "area": 8}]},
	"strider": {
		"p": [{"dex": 8}, {"crit": 2}, {"inc_dmg": 10}],
		"a": [{"move": 3}, {"evade": 4}, {"far": 8}], "an": ["Ghost Step", {"evade": 15, "dodge_cdr": 30}],
		"b": [{"inc_dmg": 10}, {"speed": 4}, {"crit_multi": 12}], "bn": ["Keen Eye", {"crit": 8, "crit_multi": 25}],
		"c": [{"vs_full": 12}, {"deploy_dmg": 12}, {"pierce": 1}],
		"cn1": ["Heart-Seeker", {"crit_multi": 40, "far": 25}], "cn2": ["Twin Snare", {"extra_deploy": 1, "deploy_dmg": 15}],
		"key": ["Arrow Storm", {"proj_add": 2, "pierce": 1, "dmg_more": -10}],
		"i": [{"dex": 8}, {"res_all": 4}],
		"o": [{"cdr": 5}, {"poison": 12}], "o2": ["Venom Tips", {"poison": 30, "dot": 25}]},
	"shade": {
		"p": [{"crit": 2}, {"dex": 8}, {"dmg_chaos": 10}],
		"a": [{"evade": 4}, {"dur": 8}, {"deploy_dmg": 12}], "an": ["Long Shadow", {"dur": 25, "deploy_dmg": 25}],
		"b": [{"dmg_chaos": 10}, {"poison": 12}, {"dot": 12}], "bn": ["Snake's Tooth", {"poison": 30, "dot": 30}],
		"c": [{"crit_multi": 12}, {"cull": 3}, {"leech": 1}],
		"cn1": ["Contagion", {"spread": 1, "dmg_chaos": 20}], "cn2": ["Executioner", {"cull": 8, "vs_full": 30}],
		"key": ["Glass Fang", {"crit": 12, "crit_multi": 100, "life_pct": -20}],
		"i": [{"dex": 8}, {"mana_pct": 6}],
		"o": [{"int": 8}, {"cdr": 5}], "o2": ["Quiet Mind", {"cdr": 12, "mregen": 3}]},
	"arcanist": {
		"p": [{"int": 8}, {"mana_pct": 6}, {"inc_elem": 10}],
		"a": [{"mregen": 2}, {"mana_pct": 6}, {"cdr": 4}], "an": ["Deep River", {"mana_pct": 30, "mregen": 5}],
		"b": [{"dmg_fire": 10}, {"ignite": 12}, {"area": 6}], "bn": ["Pyre", {"dmg_fire": 30, "dot": 30}],
		"c": [{"inc_elem": 10}, {"chill": 12}, {"dmg_light": 10}],
		"cn1": ["Winter", {"freeze_chance": 8, "vs_chilled": 25}], "cn2": ["Forked", {"chain_add": 2, "proj_add": 1}],
		"key": ["Overload", {"elem_more": 35, "mana_pct": -25}],
		"i": [{"int": 8}, {"res_all": 4}],
		"o": [{"int": 8}, {"less_taken": 3}], "o2": ["Ice Skin", {"less_taken": 8, "armor_pct": 20}]},
	"warden": {
		"p": [{"str": 5, "int": 5}, {"armor_pct": 8}, {"life_pct": 4}],
		"a": [{"block": 4}, {"armor_pct": 8}, {"res_all": 4}], "an": ["Shield Vow", {"block": 15, "armor_pct": 20}],
		"b": [{"dmg_light": 10}, {"dur": 8}, {"area": 6}], "bn": ["Sanctum", {"area": 18, "dur": 20}],
		"c": [{"regen": 2}, {"dmg_fire": 10}, {"boss_more": 8}],
		"cn1": ["Halo", {"aura": 0.35, "regen_pct": 1.0}], "cn2": ["Crusader", {"boss_more": 30, "dmg_more": 8}],
		"key": ["Unbroken", {"block": 20, "res_all": 20, "move": -10}],
		"i": [{"str": 8}, {"int": 8}],
		"o": [{"buff_power": 8}, {"str": 8}], "o2": ["Martyr's Flame", {"ignite": 30, "dmg_fire": 25}]},
}

static var _nodes = {}

# id -> {"cls", "key", "kind": "start"/"small"/"notable"/"keystone", "name", "stats", "pos", "links"}
static func nodes() -> Dictionary:
	if not _nodes.is_empty(): return _nodes
	for s in ORDER.size():
		var cls = ORDER[s]
		var data = SECTORS[cls]
		var seen = {}  # small nodes taken so far, per group
		for key in LAYOUT:
			var kind = "start" if key == "start" else ("keystone" if key in KEYSTONE else ("notable" if key in NOTABLE else "small"))
			var entry = {"cls": cls, "key": key, "kind": kind, "name": "", "stats": {}, "links": [],
				"pos": Vector2.from_angle(deg_to_rad(-90.0 + 60.0 * s + LAYOUT[key][1])) * LAYOUT[key][0]}
			if kind == "small":
				var group = key.left(1)
				var i = seen.get(group, 0)
				seen[group] = i + 1
				entry.stats = data[group][i]
			elif kind != "start":
				entry.name = data[key][0]
				entry.stats = data[key][1]
			_nodes[cls + "." + key] = entry
	for s in ORDER.size():
		for link in LINKS:
			var from = ORDER[s] + "." + link[0]
			var to = (ORDER[(s + 1) % ORDER.size()] + "." + link[1].substr(1)) if link[1].begins_with("+") else ORDER[s] + "." + link[1]
			_nodes[from].links.append(to)
			_nodes[to].links.append(from)
	return _nodes

static func start_of(cls: String) -> String:
	return cls + ".start"

# can every taken node still be walked to from the class's start?
static func connected(cls: String, taken: Array) -> bool:
	var all = nodes()
	var seen = {start_of(cls): true}
	var todo = [start_of(cls)]
	while not todo.is_empty():
		for n in all[todo.pop_back()].links:
			if n in taken and not seen.has(n):
				seen[n] = true
				todo.append(n)
	return taken.all(func(id): return seen.has(id))
