extends RefCounted
# The character: level, gear, item generation, derived stats and saving.

const D = preload("res://scripts/data.gd")
const Q = preload("res://scripts/quests.gd")
const B = preload("res://scripts/build.gd")
const BAL = preload("res://scripts/balance.gd")
const C = preload("res://scripts/craft.gd")
const P = preload("res://scripts/passives.gd")

const SLOTS = ["weapon", "offhand", "helm", "body", "gloves", "boots", "belt", "amulet", "ring1", "ring2", "charm1", "charm2", "charm3"]
const RARITY_NAMES = ["Normal", "Magic", "Rare", "Unique"]
const RARITY_COLORS = [Color(0.85, 0.85, 0.85), Color(0.45, 0.6, 1.0), Color(1.0, 0.88, 0.35), Color(0.85, 0.48, 0.2)]
const BAG_SIZE = 40
const MAX_LEVEL = 80

var slot_id = 0
var hub = ""  # the hub last visited
var quests = {}  # quest id -> {"n": progress, "paid": bool}
var cls = "reaver"
var char_name = "Hero"
var level = 1
var xp = 0
var gold = 0
var passives = []  # node ids taken on the passive tree
var hearts = {}  # skill index "0".."3" -> list of heart ids
var awakening = ""
var gifts = []  # indices of the Awakening gifts taken
var sandbox = false  # test hunter: everything unlocked
var learned = []  # skill ids this hunter knows
var slots = ["", "", "", ""]  # the skills on RMB, Q, E, R
var gems = 0  # unused Skill Gems
var parts = {}  # monster parts and boss trophies -> how many
var gear = {}
var bag = []
var unlocked = ["saltshore"]
var killed = []
var hunt_best = 0  # highest night of the Hunt completed
var hunt_kills = 0

# derived
var st = {}

static func roll_item(ilvl, rarity_bonus = 0.0, force_slot = "", force_rarity = -1):
	var rarity = force_rarity
	if rarity < 0:
		var r = randf()
		var b = 1.0 + rarity_bonus
		if r < BAL.UNIQUE_DROP * b: rarity = 3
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
		var options = Q.UNIQUES.filter(func(u): return u[1] == slot or (slot in ["shield", "quiver", "focus"] and u[1] == "amulet"))
		if options.is_empty():
			rarity = 2
		else:
			return unique_item(options[randi() % options.size()][0], ilvl)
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

static func unique_item(name: String, ilvl: int) -> Dictionary:
	var u = Q.unique(name)
	var item = _base_item(u[2] if u[1] == "offhand" else u[1], u[2], ilvl)
	item.name = u[0]
	item.rarity = 3
	item.flavor = u[4]
	for k in u[3]:
		item.stats[k] = item.stats.get(k, 0) + u[3][k]
	return item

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

static func stat_text(k, v):
	if k == "block": return "%d%% chance to block" % v
	if D.AFFIXES.has(k): return D.AFFIXES[k][0] % v
	return "\n".join(B.stat_lines({k: v}))

static func describe(item):
	var lines = []
	var temper = int(item.get("temper", 0))
	if temper > 0: lines.append("Tempered +%d" % temper)
	if item.slot == "charm":
		lines.append(D.CHARMS[item.type].text)
		return lines
	if item.slot == "weapon":
		var dmg = damage_of(item)
		lines.append("%s  -  %d to %d damage, %.2f per second" % [item.type.capitalize(), dmg[0], dmg[1], item.aps])
	var stats = stats_of(item)
	for k in stats:
		var text = stat_text(k, stats[k])
		if text != "":
			lines.append(text + ("  (imbued)" if item.get("imbue", "") == k else ""))
	if item.has("flavor"):
		lines.append("\"%s\"" % item.flavor)
	return lines

static func price(item):
	return int((8 + item.ilvl * 4) * [1, 2.5, 6, 15][item.rarity])

# ---------- crafting ----------
static func _boost(item):
	return 1.0 + BAL.TEMPER_STEP * int(item.get("temper", 0))

# an item's stats with tempering and imbuing applied
static func stats_of(item):
	var out = {}
	for k in item.stats:
		var v = item.stats[k]
		out[k] = int(round(v * _boost(item))) if v > 0 else v
	var key = item.get("imbue", "")
	if key != "" and D.AFFIXES.has(key):
		var a = D.AFFIXES[key]
		out[key] = out.get(key, 0) + int(round(((a[1] + a[2]) / 2.0 + a[3] * (item.ilvl - 1) * 0.8) * _boost(item)))
	return out

static func damage_of(item):
	return [int(round(item.min * _boost(item))), int(round(item.max * _boost(item)))]

func has_parts(cost, price_gold):
	if gold < price_gold: return false
	for id in cost:
		if parts.get(id, 0) < cost[id]: return false
	return true

func _pay(cost, price_gold):
	gold -= price_gold
	for id in cost: parts[id] -= cost[id]

func temper_cost(item):
	var next = int(item.get("temper", 0)) + 1
	var id = "hide" if item.slot in ["helm", "body", "gloves", "boots", "belt", "offhand"] else ("fang" if item.slot == "weapon" else "glow")
	var cost = {id: BAL.TEMPER_PARTS * next}
	if next > BAL.TEMPER_MAX: cost["moon"] = BAL.TEMPER_MOON * (next - BAL.TEMPER_MAX)
	return {"parts": cost, "gold": BAL.TEMPER_GOLD * next}

func temper(s):
	var item = gear.get(s)
	if item == null or item.slot == "charm" or int(item.get("temper", 0)) >= BAL.TEMPER_MOON_MAX: return false
	var c = temper_cost(item)
	if not has_parts(c.parts, c.gold): return false
	_pay(c.parts, c.gold)
	item.temper = int(item.get("temper", 0)) + 1
	recalc()
	return true

# one imbued line per item; imbuing again replaces it
func imbue(s, part, key):
	var item = gear.get(s)
	if item == null or item.slot == "charm" or not key in C.IMBUE.get(part, []): return false
	var c = {part: BAL.IMBUE_PARTS}
	if not has_parts(c, BAL.IMBUE_GOLD): return false
	_pay(c, BAL.IMBUE_GOLD)
	item.imbue = key
	recalc()
	return true

func relic_cost(boss):
	var cost = C.RELICS[boss].parts.duplicate()
	cost[boss] = 1
	return cost

func make_relic(boss):
	var r = C.RELICS[boss]
	var cost = relic_cost(boss)
	if bag.size() >= BAG_SIZE or not has_parts(cost, r.gold): return false
	_pay(cost, r.gold)
	var type = r.type if r.slot != "weapon" else D.CLASSES[cls].weapon
	# relics keep pace with how deep into the Hunt you have been
	var item = _base_item(r.slot, type, maxi(level, 58 + 2 * (hunt_best - 1) if hunt_best > 0 else 1))
	item.name = r.name
	item.rarity = 3
	item.flavor = "Made from the " + C.TROPHIES[boss]
	for k in r.stats: item.stats[k] = item.stats.get(k, 0) + r.stats[k]
	bag.append(item)
	return true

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
	learned = D.CLASSES[cls].skills.slice(0, 2)
	slots = [learned[0], learned[1], "", ""]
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
		var stats = stats_of(gear[s])
		for k in stats:
			t[k] = t.get(k, 0) + stats[k]
	for stats in build_stats():
		for k in stats:
			t[k] = t.get(k, 0) + stats[k]
	var all_res = t.get("res_all", 0)
	for k in ["res_fire", "res_cold", "res_light", "res_chaos"]:
		t[k] = t.get(k, 0) + all_res
	var strn = c.str + (level - 1) * (2 if c.str >= 14 else 1) + t.get("str", 0)
	var dex = c.dex + (level - 1) * (2 if c.dex >= 14 else 1) + t.get("dex", 0)
	var intel = c.int + (level - 1) * (2 if c.int >= 13 else 1) + t.get("int", 0)
	var w = gear["weapon"]
	var wd = damage_of(w)
	st = {
		"str": strn, "dex": dex, "int": intel,
		"life": int((c.life + (level - 1) * 14 + strn * 2 + t.get("life", 0)) * (1.0 + t.get("life_pct", 0) / 100.0)),
		"mana": int((c.mana + (level - 1) * 4 + intel + t.get("mana", 0)) * (1.0 + t.get("mana_pct", 0) / 100.0)),
		"min": wd[0] + t.get("add_dmg", 0) + level, "max": wd[1] + t.get("add_dmg", 0) + level * 2,
		"aps": w.aps * (1.0 + (t.get("speed", 0) + dex * 0.2) / 100.0),
		"speed": 1.0 + (t.get("speed", 0) + dex * 0.2) / 100.0,
		"crit": 5.0 + t.get("crit", 0) + dex * 0.08,
		"inc_dmg": t.get("inc_dmg", 0) + (strn + intel + dex) * 0.25,
		"inc_elem": t.get("inc_elem", 0) + intel * 0.3,
		"inc_phys": strn * 0.3,
		"armor": (t.get("armor", 0) + strn) * (1.0 + t.get("armor_pct", 0) / 100.0),
		"block": min(75, t.get("block", 0)),
		"res_fire": min(75, t.get("res_fire", 0)), "res_cold": min(75, t.get("res_cold", 0)),
		"res_light": min(75, t.get("res_light", 0)), "res_chaos": min(75, t.get("res_chaos", 0)),
		"move": 4.6 * (1.0 + t.get("move", 0) / 100.0),
		"regen": 1.0 + level * 0.3 + t.get("regen", 0),
		"mregen": 4.0 + intel * 0.12 + t.get("mregen", 0),
		"leech": t.get("leech", 0),
		"rarity": t.get("rarity", 0) / 100.0,
	}
	# everything else from the tree and Awakening, read by world.gd
	for k in EXTRA:
		st[k] = t.get(k, 0)
	st.evade = min(60, st.evade)
	st.less_taken = min(60, st.less_taken)
	st.cdr = min(50, st.cdr)

const EXTRA = ["cdr", "crit_multi", "dmg_fire", "dmg_light", "dmg_chaos", "dmg_phys", "dot", "poison", "evade", "pierce", "kill_heal",
	"flask", "elem_more", "dmg_more", "less_taken", "far", "moving", "low_life", "vs_full", "vs_chilled", "boss_more",
	"deploy_dmg", "extra_deploy", "explode", "shatter", "spread", "rage", "storm", "aura", "aftershock", "proj_add",
	"chain_add", "buff_dur", "buff_power", "area", "dur", "ignite", "chill", "freeze_chance", "shock", "cull", "dodge_cdr", "regen_pct"]

# the stat blocks granted by passive nodes and Awakening gifts
func build_stats():
	var out = []
	for id in passives:
		out.append(P.nodes()[id].stats)
	if awakening != "" and B.AWAKENINGS.has(awakening):
		for i in gifts:
			out.append(B.AWAKENINGS[awakening].nodes[i][2])
	return out

# ---------- Hearts ----------
func owned_hearts():
	if sandbox: return B.HEARTS.keys()
	var out = []
	for boss in killed:
		for area in [D.AREAS.get(boss)]:
			if area != null and B.heart_of(area.boss) != "": out.append(B.heart_of(area.boss))
	return out

func heart_slots():
	return 2 if level >= 12 else 1

func hearts_in(skill):
	return hearts.get(str(skill), [])

# a Heart can only be in one skill at a time
func set_heart(skill, heart):
	var list = hearts_in(skill).duplicate()
	if heart in list:
		list.erase(heart)
	else:
		for k in hearts:
			hearts[k].erase(heart)
		list = hearts_in(skill).duplicate()
		list.append(heart)
		while list.size() > heart_slots(): list.pop_front()
	hearts[str(skill)] = list

# ---------- passive tree ----------
# one point for every level gained
func passive_points() -> int:
	return maxi(0, level - 1 - passives.size())

# is the node next to something already taken?
func passive_near(id) -> bool:
	if not P.nodes().has(id) or P.nodes()[id].kind == "start" or id in passives: return false
	var start = P.start_of(cls)
	return P.nodes()[id].links.any(func(n): return n == start or n in passives)

func take_passive(id) -> bool:
	if passive_points() <= 0 or not passive_near(id): return false
	passives.append(id)
	recalc()
	return true

func refund_cost() -> int:
	return BAL.REFUND_GOLD * level

# only from the outer end: what stays must remain connected
func can_refund(id) -> bool:
	return id in passives and P.connected(cls, passives.filter(func(n): return n != id))

func refund_passive(id) -> bool:
	if not can_refund(id) or gold < refund_cost(): return false
	gold -= refund_cost()
	passives.erase(id)
	recalc()
	return true

# is this list of nodes one a character could really have?
func passives_ok(list) -> bool:
	if not list is Array or list.size() > maxi(0, level - 1): return false
	var seen = {}
	for id in list:
		if not id is String or seen.has(id) or not P.nodes().has(id) or P.nodes()[id].kind == "start": return false
		seen[id] = true
	return P.connected(cls, list)

# ---------- Awakening ----------
func gift_limit():
	if sandbox or "keep" in killed: return 4
	return 2 if "gallows" in killed else 0

func take_gift(name, i):
	if gift_limit() == 0: return
	if awakening != name:
		awakening = name
		gifts = []
	if i in gifts: gifts.erase(i)
	elif gifts.size() < gift_limit(): gifts.append(i)
	recalc()

# a ready-made hunter for trying things out
func make_sandbox(at_level = 24):
	sandbox = true
	level = at_level
	gold = 300 * at_level + 1000
	unlocked = D.AREAS.keys()
	learned = D.SKILLS.keys()
	slots = D.CLASSES[cls].skills.duplicate()
	for s in ["weapon", "body", "helm", "boots", "gloves", "amulet"]:
		var it = roll_item(at_level - 2, 0.0, "shield" if s == "offhand" else s, 2)
		if s == "weapon":
			while it.type != D.CLASSES[cls].weapon:
				it = roll_item(at_level - 2, 0.0, s, 2)
		gear[s] = it
	for k in C.PARTS: parts[k] = 250
	for k in C.TROPHIES: parts[k] = 1
	parts["moon"] = 60
	recalc()

func hunt_open():
	return sandbox or "last" in killed

# is there a skill in this slot?
func skill_unlocked(i):
	return slots[i] != ""

func skill_in(i) -> String:
	return slots[i]

# spend a Skill Gem; the new skill takes the first free slot
func learn(id) -> bool:
	if gems <= 0 or id in learned or not D.SKILLS.has(id): return false
	gems -= 1
	learned.append(id)
	var free = slots.find("")
	if free >= 0: slots[free] = id
	return true

# putting a skill that is already slotted swaps the two
func set_slot(i, id) -> bool:
	if not id in learned or i < 0 or i > 3: return false
	var j = slots.find(id)
	if j >= 0: slots[j] = slots[i]
	slots[i] = id
	return true

func forget_cost() -> int:
	return BAL.FORGET_GOLD * level

# gives the gem back
func forget(id) -> bool:
	if not id in learned or gold < forget_cost(): return false
	gold -= forget_cost()
	learned.erase(id)
	var j = slots.find(id)
	if j >= 0: slots[j] = ""
	gems += 1
	return true

# characters from before Skill Gems keep what they had, and get gems for what they have done
func _grant_skills():
	const UNLOCK = [1, 2, 5, 8]
	learned = []
	slots = ["", "", "", ""]
	for i in 4:
		if level >= UNLOCK[i]:
			learned.append(D.CLASSES[cls].skills[i])
			slots[i] = D.CLASSES[cls].skills[i]
	gems = 2
	for id in quests:
		if quests[id] is Dictionary and quests[id].get("paid", false) and Q.gem_for(id) > 0: gems += 1
	for act in D.ACTS:
		if act.areas.back() in killed: gems += 1

# ---------- saving ----------
const FIELDS = ["cls", "char_name", "level", "xp", "gold", "passives", "hearts", "awakening", "gifts", "sandbox", "parts", "gear", "bag", "unlocked", "killed", "hunt_best", "hunt_kills", "hub", "quests", "learned", "slots", "gems"]

static func sell_price(item) -> int:
	return price(item) / 3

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
	level = int(level); xp = int(xp); gold = int(gold)
	hunt_best = int(hunt_best); hunt_kills = int(hunt_kills); gems = int(gems)
	if not d.has("learned"): _grant_skills()
	gifts = gifts.map(func(i): return int(i))
	# older characters (living trees) have no passives yet, so every point is free
	if not passives_ok(passives): passives = []
	for k in parts: parts[k] = int(parts[k])
	# bosses beaten before a new act existed still open the way to it
	for id in killed:
		for n in D.AREAS.get(id, {}).get("next", []):
			if not n in unlocked: unlocked.append(n)
	# characters from before crafting get the trophies of bosses they have beaten
	if not d.has("parts"):
		for id in killed:
			if D.AREAS.has(id): parts[D.AREAS[id].boss] = 1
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
	for k in ["rarity", "ilvl", "min", "max", "temper"]:
		if item.has(k): item[k] = int(item[k])
	for k in item.stats:
		item.stats[k] = int(item.stats[k])
