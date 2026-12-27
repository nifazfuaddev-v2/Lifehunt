extends RefCounted
# The character: level, gear, item generation, derived stats and saving.

const D = preload("res://scripts/data.gd")

const SLOTS = ["weapon", "offhand", "helm", "body", "gloves", "boots", "belt", "amulet", "ring1", "ring2", "charm1", "charm2", "charm3"]
const RARITY_NAMES = ["Normal", "Magic", "Rare", "Unique"]
const RARITY_COLORS = [Color(0.85, 0.85, 0.85), Color(0.45, 0.6, 1.0), Color(1.0, 0.88, 0.35), Color(0.85, 0.48, 0.2)]
const BAG_SIZE = 40
const MAX_LEVEL = 40

var slot_id = 0
var cls = "reaver"
var char_name = "Hero"
var level = 1
var xp = 0
var gold = 0
var passive_points = 0  # spent on the passive tree in Stage 2
var gear = {}
var bag = []
var unlocked = ["saltshore"]
var killed = []

# derived
var st = {}

static func roll_item(ilvl, rarity_bonus = 0.0, force_slot = "", force_rarity = -1):
	var rarity = force_rarity
	if rarity < 0:
		var r = randf()
		var b = 1.0 + rarity_bonus
		if r < 0.02 * b: rarity = 3
		elif r < 0.14 * b: rarity = 2
		elif r < 0.50 * b: rarity = 1
		else: rarity = 0
	var slot = force_slot
	if slot == "":
		var pool = ["weapon", "weapon", "weapon", "shield", "quiver", "focus", "helm", "body", "gloves", "boots", "belt", "amulet", "ring", "ring", "charm"]
		slot = pool[randi() % pool.size()]
	if slot == "charm":
		var key = D.CHARMS.keys()[randi() % D.CHARMS.size()]
		return {"name": D.CHARMS[key].name, "slot": "charm", "type": key, "rarity": 1, "ilvl": ilvl, "stats": {}}
	if rarity == 3:
		var options = D.UNIQUES.filter(func(u): return u.slot == slot or (slot in ["shield", "quiver", "focus"] and u.slot == "amulet"))
		if options.is_empty():
			rarity = 2
		else:
			var u = options[randi() % options.size()]
			var item = _base_item(u.slot, u.type, ilvl)
			item.name = u.name
			item.rarity = 3
			item.flavor = u.flavor
			for k in u.stats:
				item.stats[k] = item.stats.get(k, 0) + u.stats[k]
			return item
	var type = slot
	if slot == "weapon":
		type = D.WEAPONS.keys()[randi() % D.WEAPONS.size()]
	var out = _base_item(slot, type, ilvl)
	out.rarity = rarity
	var count = 0
	if rarity == 1: count = randi_range(1, 2)
	elif rarity == 2: count = randi_range(3, 5)
	var keys = D.AFFIXES.keys()
	keys.shuffle()
	var kind = slot if slot == "weapon" else type
	for k in keys:
		if count <= 0: break
		var a = D.AFFIXES[k]
		if not ("" in a[4] or kind in a[4]): continue
		out.stats[k] = out.stats.get(k, 0) + int(round(randf_range(a[1], a[2]) + a[3] * (ilvl - 1) * randf_range(0.6, 1.0)))
		count -= 1
	if rarity == 2:
		var first = ["Grim", "Storm", "Dread", "Ash", "Raven", "Doom", "Salt", "Iron", "Pale", "Wyrm"]
		var second = ["Bite", "Ward", "Grasp", "Song", "Mark", "Veil", "Root", "Spur", "Knell", "Coil"]
		out.name = "%s %s (%s)" % [first[randi() % 10], second[randi() % 10], out.name]
	elif rarity == 1:
		out.name = "Enchanted " + out.name
	return out

static func _base_item(slot, type, ilvl):
	var tier = clampi(int((ilvl - 1) / 5.0), 0, 2)
	var item = {"slot": slot, "type": type, "rarity": 0, "ilvl": ilvl, "stats": {}}
	if slot == "weapon":
		var w = D.WEAPONS[type]
		var scale = 1.0 + 0.17 * (ilvl - 1)
		item.name = w.names[tier]
		item.min = int(round(w.min * scale))
		item.max = int(round(w.max * scale))
		item.aps = w.aps
		for k in ["crit", "leech", "inc_elem"]:
			if w.has(k): item.stats[k] = w[k]
	else:
		var a = D.ARMOURS[type]
		if slot in ["shield", "quiver", "focus"]:
			item.slot = "offhand"
		item.name = a.names[tier]
		if a.armor > 0:
			item.stats["armor"] = int(round(a.armor * (1.0 + 0.15 * (ilvl - 1))))
		for k in ["move", "life", "block", "inc_dmg", "inc_elem", "mana"]:
			if a.has(k): item.stats[k] = a[k]
	return item

static func describe(item):
	var lines = []
	if item.slot == "charm":
		lines.append(D.CHARMS[item.type].text)
		return lines
	if item.slot == "weapon":
		lines.append("%s  -  %d to %d damage, %.2f per second" % [item.type.capitalize(), item.min, item.max, item.aps])
	for k in item.stats:
		if k == "block":
			lines.append("%d%% chance to block" % item.stats[k])
		elif D.AFFIXES.has(k):
			lines.append(D.AFFIXES[k][0] % item.stats[k])
	if item.has("flavor"):
		lines.append("\"%s\"" % item.flavor)
	return lines

static func price(item):
	return int((8 + item.ilvl * 4) * [1, 2.5, 6, 15][item.rarity])

func create(new_cls, new_name, new_slot):
	cls = new_cls
	char_name = new_name
	slot_id = new_slot
	var w = _base_item("weapon", D.CLASSES[cls].weapon, 1)
	gear = {"weapon": w}
	if cls in ["reaver", "warden"]:
		gear["body"] = _base_item("body", "body", 1)
	if cls == "strider":
		gear["offhand"] = _base_item("quiver", "quiver", 1)
	gear["charm1"] = {"name": "Mercy Charm", "slot": "charm", "type": "mercy", "rarity": 1, "ilvl": 1, "stats": {}}
	recalc()

func xp_needed():
	return int(60 * pow(level, 1.6))

func gain_xp(amount):
	if level >= MAX_LEVEL: return 0
	xp += amount
	var gained = 0
	while xp >= xp_needed() and level < MAX_LEVEL:
		xp -= xp_needed()
		level += 1
		passive_points += 1
		gained += 1
	if gained > 0: recalc()
	return gained

func slot_for(item):
	if item.slot == "ring":
		return "ring1" if not gear.has("ring1") or gear.has("ring2") else "ring2"
	if item.slot == "charm":
		for s in ["charm1", "charm2", "charm3"]:
			if not gear.has(s): return s
		return "charm1"
	return item.slot

func equip(index):
	var item = bag[index]
	var s = slot_for(item)
	bag.remove_at(index)
	if gear.has(s): bag.append(gear[s])
	gear[s] = item
	recalc()

func unequip(s):
	if s == "weapon" or not gear.has(s) or bag.size() >= BAG_SIZE: return
	bag.append(gear[s])
	gear.erase(s)
	recalc()

func recalc():
	var c = D.CLASSES[cls]
	var t = {}
	for s in gear:
		for k in gear[s].stats:
			t[k] = t.get(k, 0) + gear[s].stats[k]
	var strn = c.str + (level - 1) * (2 if c.str >= 14 else 1) + t.get("str", 0)
	var dex = c.dex + (level - 1) * (2 if c.dex >= 14 else 1) + t.get("dex", 0)
	var intel = c.int + (level - 1) * (2 if c.int >= 13 else 1) + t.get("int", 0)
	var w = gear["weapon"]
	st = {
		"str": strn, "dex": dex, "int": intel,
		"life": c.life + (level - 1) * 14 + strn * 2 + t.get("life", 0),
		"mana": c.mana + (level - 1) * 4 + intel + t.get("mana", 0),
		"min": w.min + t.get("add_dmg", 0) + level, "max": w.max + t.get("add_dmg", 0) + level * 2,
		"aps": w.aps * (1.0 + (t.get("speed", 0) + dex * 0.2) / 100.0),
		"speed": 1.0 + (t.get("speed", 0) + dex * 0.2) / 100.0,
		"crit": 5.0 + t.get("crit", 0) + dex * 0.08,
		"inc_dmg": t.get("inc_dmg", 0) + (strn + intel + dex) * 0.25,
		"inc_elem": t.get("inc_elem", 0) + intel * 0.3,
		"inc_phys": strn * 0.3,
		"armor": t.get("armor", 0) + strn,
		"block": t.get("block", 0),
		"res_fire": min(75, t.get("res_fire", 0)), "res_cold": min(75, t.get("res_cold", 0)),
		"res_light": min(75, t.get("res_light", 0)), "res_chaos": min(75, t.get("res_chaos", 0)),
		"move": 4.6 * (1.0 + t.get("move", 0) / 100.0),
		"regen": 1.0 + level * 0.3 + t.get("regen", 0),
		"mregen": 4.0 + intel * 0.12 + t.get("mregen", 0),
		"leech": t.get("leech", 0),
		"rarity": t.get("rarity", 0) / 100.0,
	}

func skill_unlocked(i):
	return level >= D.SKILL_UNLOCK[i]

# ---------- saving ----------
const FIELDS = ["cls", "char_name", "level", "xp", "gold", "passive_points", "gear", "bag", "unlocked", "killed"]

static func path(i):
	return "user://hero%d.json" % i

func to_dict():
	var d = {}
	for f in FIELDS:
		d[f] = get(f)
	return d

func from_dict(d):
	for f in FIELDS:
		if d.has(f): set(f, d[f])
	level = int(level); xp = int(xp); gold = int(gold); passive_points = int(passive_points)
	for item in gear.values() + bag:
		_fix_ints(item)
	recalc()

func save():
	var d = to_dict()
	var tmp = path(slot_id) + ".tmp"
	var file = FileAccess.open(tmp, FileAccess.WRITE)
	if file == null: return
	file.store_string(JSON.stringify(d))
	file.close()
	DirAccess.rename_absolute(tmp, path(slot_id))

# keep characters made before the game was renamed
static func import_old_saves():
	if FileAccess.file_exists("user://imported"): return
	var old = OS.get_user_data_dir().get_base_dir().path_join("Ember of the Deep")
	for i in 3:
		var from = old.path_join("hero%d.json" % i)
		if FileAccess.file_exists(from) and not FileAccess.file_exists(path(i)):
			DirAccess.copy_absolute(from, ProjectSettings.globalize_path(path(i)))
	var mark = FileAccess.open("user://imported", FileAccess.WRITE)
	if mark != null: mark.store_string("1")

static func peek(i):
	if not FileAccess.file_exists(path(i)): return null
	var d = JSON.parse_string(FileAccess.get_file_as_string(path(i)))
	return d if d is Dictionary else null

func load_slot(i):
	var d = peek(i)
	if d == null: return false
	slot_id = i
	from_dict(d)
	return true

static func _fix_ints(item):
	for k in ["rarity", "ilvl", "min", "max"]:
		if item.has(k): item[k] = int(item[k])
	for k in item.stats:
		item.stats[k] = int(item.stats[k])
