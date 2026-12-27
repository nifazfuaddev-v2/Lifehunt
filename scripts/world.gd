extends RefCounted
# Simulation of one area: map, players, monsters, bosses, skills, loot.
# Solo and hosted games run it in full. A joined player only mirrors it (see sync.gd).
# Positions are in tile units; view.gd turns them into isometric pixels.

const D = preload("res://scripts/data.gd")
const Hero = preload("res://scripts/hero.gd")
const Player = preload("res://scripts/player.gd")

signal message(text, color)
signal sound(name)
signal wiped  # every player is down
signal boss_killed(area)
signal reward(peer, kind, value)  # "xp", "gold" or "item" for one player

var area_id = "town"
var area = {}
var is_town = false
var players = {}  # peer id -> Player
var local  # the Player on this computer
var next_id = 0
var out_fx = []  # effects, numbers and sounds still to be sent to joined players
var out_texts = []
var out_sounds = []

var W = 0
var H = 0
var grid = PackedByteArray()
var rooms = []

var enemies = []
var shots = []
var zones = []
var texts = []
var drops = []
var fx = []
var boss = null
var portal = null
var time = 0.0
var shake = 0.0

func setup(id):
	area_id = id
	is_town = id == "town"
	if is_town:
		area = {"name": "Dighi Village", "level": 1, "floor": Color(0.42, 0.31, 0.2), "wall": Color(0.2, 0.32, 0.16)}
		W = 20; H = 20
		grid.resize(W * H)
		grid.fill(0)
		_carve(Rect2i(3, 3, 14, 14))
		rooms = [Rect2i(3, 3, 14, 14)]
	else:
		area = D.AREAS[id]
		_generate()
		_populate()

func spawn_point():
	if is_town: return Vector2(10, 12)
	return Vector2(rooms[0].get_center()) + Vector2(0.5, 0.5)

func add_player(peer, hero):
	var p = Player.new()
	p.setup(peer, hero)
	p.pos = spawn_point()
	var before = _crowd()
	players[peer] = p
	_rescale(before)
	return p

func remove_player(peer):
	var before = _crowd()
	players.erase(peer)
	_rescale(before)

# monsters get tougher with every extra player
func _crowd():
	return 1.0 + 0.6 * max(0, players.size() - 1)

func _rescale(before):
	var k = _crowd() / before
	for e in enemies:
		e.hp *= k
		e.max *= k

func emit_sound(name):
	out_sounds.append(name)
	sound.emit(name)

func add_fx(f):
	fx.append(f)
	out_fx.append(f)

func say_at(at, text, color, big = false):
	var t = {"pos": at, "text": text, "color": color, "t": 0.9, "big": big}
	texts.append(t)
	out_texts.append(t)

# ---------- map ----------
func _carve(r):
	for y in range(max(1, r.position.y), min(H - 1, r.end.y)):
		for x in range(max(1, r.position.x), min(W - 1, r.end.x)):
			grid[y * W + x] = 1

func _generate():
	W = 90; H = 90
	grid.resize(W * H)
	grid.fill(0)
	rooms = []
	var tries = 0
	while rooms.size() < area.rooms and tries < 4000:
		tries += 1
		if tries % 600 == 0:  # painted into a corner: start over
			rooms = []
			grid.fill(0)
		var last = rooms.size() == area.rooms - 1
		var size = Vector2i(17, 17) if last else Vector2i(randi_range(8, 12), randi_range(8, 12))
		var p
		if rooms.is_empty():
			p = Vector2i(randi_range(3, W - 20), randi_range(3, H - 20))
		else:
			var prev = rooms.back().get_center()
			var dir = Vector2.from_angle(randf() * TAU)
			p = prev + Vector2i(dir * randf_range(14, 19)) - size / 2
		var r = Rect2i(p, size)
		if r.position.x < 2 or r.position.y < 2 or r.end.x > W - 2 or r.end.y > H - 2: continue
		var bad = false
		for o in rooms:
			if o.grow(1).intersects(r): bad = true
		if bad: continue
		if not rooms.is_empty():
			_corridor(rooms.back().get_center(), r.get_center())
		rooms.append(r)
		_carve(r)

func _corridor(a, b):
	var mid = Vector2i(b.x, a.y) if randf() < 0.5 else Vector2i(a.x, b.y)
	for seg in [[a, mid], [mid, b]]:
		var r = Rect2i(seg[0], Vector2i.ONE).expand(seg[1])
		_carve(Rect2i(r.position - Vector2i(1, 1), r.size + Vector2i(2, 2)))

func solid(p):
	var x = int(floor(p.x)); var y = int(floor(p.y))
	if x < 0 or y < 0 or x >= W or y >= H: return true
	return grid[y * W + x] == 0

func _fits(p, r):
	return not (solid(p + Vector2(r, r)) or solid(p + Vector2(-r, r)) or solid(p + Vector2(r, -r)) or solid(p + Vector2(-r, -r)))

func slide(p, delta, r):
	r = min(r, 0.45)
	var steps = int(ceil(delta.length() / 0.3))
	for i in steps:
		var d = delta / steps
		if _fits(p + Vector2(d.x, 0), r): p.x += d.x
		if _fits(p + Vector2(0, d.y), r): p.y += d.y
	return p

func sees(a, b):
	var n = int(a.distance_to(b) * 2) + 1
	for i in n:
		if solid(a.lerp(b, float(i) / n)): return false
	return true

# ---------- monsters ----------
func _power(level):
	return 1.0 + 0.42 * (level - 1)

func make_enemy(type, p, rare = false):
	var m = D.MONSTERS[type]
	var hp = m.hp * _power(area.level)
	next_id += 1
	var e = {"id": next_id, "type": type, "name": m.name, "ai": m.ai, "pos": p, "r": m.r, "hp": hp, "max": hp,
		"dmg": m.dmg * (1.0 + 0.12 * (area.level - 1)), "speed": m.speed * randf_range(0.9, 1.1), "color": m.color, "el": m.el,
		"cd": randf_range(0.5, 1.5), "state": "idle", "t": 0.0, "dir": Vector2(), "frozen": 0.0, "flash": 0.0,
		"rare": rare, "boss": false, "mods": [], "xp": int((5 + area.level * 3) * m.hp / 22.0)}
	if rare:
		var mods = ["Hasty", "Mighty", "Tough", "Frostbound", "Volatile"]
		mods.shuffle()
		e.mods = mods.slice(0, 2)
		e.hp *= 3.5; e.xp *= 5; e.r *= 1.25
		if "Hasty" in e.mods: e.speed *= 1.4
		if "Mighty" in e.mods: e.dmg *= 1.5
		if "Tough" in e.mods: e.hp *= 1.6
		if "Frostbound" in e.mods: e.el = "cold"
	e.hp *= _crowd()
	e.max = e.hp
	enemies.append(e)
	return e

func _populate():
	for i in range(1, rooms.size() - 1):
		var r = rooms[i]
		var n = randi_range(4, 7)
		for j in n:
			var p = Vector2(randf_range(r.position.x + 1, r.end.x - 1), randf_range(r.position.y + 1, r.end.y - 1))
			var types = area.monsters
			make_enemy(types[randi() % types.size()], p, j == 0 and randf() < 0.28)
	var b = D.BOSSES[area.boss]
	var at = Vector2(rooms.back().get_center()) + Vector2(0.5, 0.5)
	next_id += 1
	boss = {"id": next_id, "type": area.boss, "name": b.name, "ai": "boss", "pos": at, "r": b.r, "hp": float(b.hp), "max": float(b.hp), "dmg": float(b.dmg),
		"speed": b.speed, "color": b.color, "el": b.el, "cd": 2.0, "state": "idle", "t": 0.0, "dir": Vector2(), "frozen": 0.0,
		"flash": 0.0, "rare": false, "boss": true, "mods": [], "xp": 80 + area.level * 30, "enraged": false, "last": "", "spin": 0.0}
	enemies.append(boss)

# ---------- players ----------
func nearest_player(at):
	var best = null
	var bd = 1.0e9
	for p in players.values():
		if p.down: continue
		var d = p.pos.distance_squared_to(at)
		if d < bd:
			best = p; bd = d
	return best

func use_flask(p, i):
	if p.down or p.flasks[i] < 1.0 or p.flask_heal[i] > 0.0: return
	p.flasks[i] -= 1.0
	p.flask_heal[i] = 1.2
	emit_sound("flask")

func dodge(p, dir):
	if p.down or p.dodge_cd > 0.0: return
	p.dodge_dir = dir if dir.length() > 0.1 else p.facing
	p.dodge_t = 0.26
	p.dodge_cd = 0.75
	emit_sound("dodge")

# slot 0 = basic attack, 1..4 = class skills
func cast(p, slot, target):
	if p.down or is_town or p.cds[slot] > 0.0 or p.dodge_t > 0.0: return false
	var hero = p.hero
	var aim = (target - p.pos).normalized()
	if aim == Vector2(): aim = p.facing
	var first_zone = zones.size()
	if slot == 0:
		var w = D.WEAPONS[hero.gear.weapon.type]
		var basic_el = "phys"
		if hero.gear.weapon.type == "wand": basic_el = "fire"
		if hero.gear.weapon.type == "staff": basic_el = "cold"
		p.facing = aim
		p.swing = 0.2
		p.cds[0] = 1.0 / (hero.st.aps * (1.0 + p.buff_value("speed")))
		if w.basic == "arc":
			_arc(p, aim, 1.8 + w.get("reach", 0.0), 1.8, 1.0, basic_el)
		else:
			_fire(p.id, p.pos, aim, 14.0, 1.0, basic_el, {})
		emit_sound("swing")
		return true
	if not hero.skill_unlocked(slot - 1): return false
	var s = D.SKILLS[D.CLASSES[hero.cls].skills[slot - 1]]
	if p.mana < s.cost:
		if not texts.any(func(t): return t.text == "No mana" and t.pos.distance_to(p.pos) < 1.0): say_at(p.pos, "No mana", Color(0.4, 0.6, 1.0))
		p.cds[slot] = 0.3
		return false
	p.mana -= s.cost
	p.facing = aim
	p.swing = 0.2
	p.cds[slot] = s.cd / (hero.st.speed * (1.0 + p.buff_value("speed")))
	var el = s.el
	var mult = s.get("mult", 1.0)
	var reach = p.pos + aim * min(p.pos.distance_to(target), 9.0)
	match s.kind:
		"arc":
			_arc(p, aim, s.radius, s.arc, mult, el)
		"proj":
			var n = s.count
			var full = s.get("spread", 0.0) > 6.0
			for i in n:
				var off = 0.0
				if full: off = TAU * i / n
				elif n > 1: off = lerp(-s.spread / 2.0, s.spread / 2.0, float(i) / (n - 1))
				_fire(p.id, p.pos, aim.rotated(off), s.speed, mult, el, s)
		"line":
			for i in s.count:
				zones.append(_blast(p.pos + aim * (1.2 + i * 1.1), s.radius, 0.07 * i, mult, el))
		"leap", "dash":
			var dest = p.pos
			var max_d = min(p.pos.distance_to(target), s.range) if s.kind == "leap" else s.range
			var d = 0.0
			while d < max_d:
				d += 0.25
				if _fits(p.pos + aim * d, 0.3): dest = p.pos + aim * d
				else: break
			if s.kind == "dash":
				for e in enemies.duplicate():
					var near = Geometry2D.get_closest_point_to_segment(e.pos, p.pos, dest)
					if near.distance_to(e.pos) < s.radius + e.r: damage_enemy(p, e, mult, el)
				add_fx({"kind": "beam", "a": p.pos, "b": dest, "color": D.ELEMENT_COLORS[el], "t": 0.25, "max": 0.25})
			else:
				zones.append(_blast(dest, s.radius, 0.0, mult, el))
				shake = 0.2
			p.pos = dest
			p.seq += 1
		"buff":
			p.buffs.append({"stats": s.buff, "t": s.dur, "name": s.name, "color": D.ELEMENT_COLORS[el]})
			add_fx({"kind": "ring", "pos": p.pos, "radius": 2.0, "color": D.ELEMENT_COLORS[el], "t": 0.4, "max": 0.4})
		"zone":
			var at = p.pos if s.get("self", false) else reach
			zones.append({"pos": at, "radius": s.radius, "delay": 0.0, "dur": s.dur, "tick": s.tick, "next": 0.0, "mult": mult, "el": el, "hostile": false, "heal": s.get("heal", 0.0)})
		"trap":
			zones.append({"pos": reach, "radius": s.radius, "delay": 0.0, "dur": 12.0, "trap": true, "arm": 0.4, "mult": mult, "el": el, "hostile": false})
		"nova":
			add_fx({"kind": "ring", "pos": p.pos, "radius": s.radius, "color": D.ELEMENT_COLORS[el], "t": 0.35, "max": 0.35})
			for e in enemies.duplicate():
				if e.pos.distance_to(p.pos) < s.radius + e.r:
					damage_enemy(p, e, mult, el)
					e.frozen = s.get("freeze", 0.0) * (0.3 if e.boss else 1.0)
		"chain":
			var from = p.pos
			var hit = []
			for j in s.jumps:
				var best = null
				var bd = s.range if j == 0 else 5.0
				var origin = reach if j == 0 else from
				for e in enemies:
					if e in hit: continue
					var d = e.pos.distance_to(origin)
					if d < bd and sees(from, e.pos):
						best = e; bd = d
				if best == null: break
				hit.append(best)
				add_fx({"kind": "beam", "a": from, "b": best.pos, "color": D.ELEMENT_COLORS[el], "t": 0.18, "max": 0.18})
				from = best.pos
				damage_enemy(p, best, mult * pow(0.9, j), el)
			if hit.is_empty():
				add_fx({"kind": "beam", "a": p.pos, "b": reach, "color": D.ELEMENT_COLORS[el], "t": 0.18, "max": 0.18})
		"blast":
			zones.append(_blast(reach, s.radius, s.delay, mult, el))
		"totem":
			zones.append({"pos": reach if sees(p.pos, reach) else p.pos, "radius": 0.4, "delay": 0.0, "dur": s.dur, "totem": true, "rate": s.rate, "next": 0.0, "mult": mult, "el": el, "hostile": false})
	for i in range(first_zone, zones.size()):
		zones[i].src = p.id
	emit_sound("cast_" + el)
	return true

func _blast(p, radius, delay, mult, el, src = 0):
	return {"pos": p, "radius": radius, "delay": delay, "total": delay, "dur": 0.0, "blast": true, "mult": mult, "el": el, "hostile": false, "src": src}

func _arc(p, aim, radius, width, mult, el):
	add_fx({"kind": "arc", "pos": p.pos, "dir": aim, "radius": radius, "width": width, "color": D.ELEMENT_COLORS[el], "t": 0.15, "max": 0.15})
	for e in enemies.duplicate():
		var d = e.pos - p.pos
		if d.length() < radius + e.r and (d.length() < 0.8 or abs(aim.angle_to(d)) < width / 2.0) and sees(p.pos, e.pos):
			damage_enemy(p, e, mult, el)

func _fire(src, from, dir, speed, mult, el, s):
	shots.append({"src": src, "pos": from + dir * 0.4, "vel": dir * speed, "mult": mult, "el": el, "hostile": false, "pierce": s.get("pierce", 0),
		"explode": s.get("explode", 0.0), "r": s.get("size", 0.25), "life": s.get("life", 1.1), "hit": []})

# ---------- damage to monsters, loot ----------
func damage_enemy(p, e, mult, el):
	if p == null or e.hp <= 0: return
	var st = p.hero.st
	var dmg = randf_range(st.min, st.max) * mult
	var inc = st.inc_dmg + p.buff_value("dmg") * 100.0 + (st.inc_phys if el == "phys" else st.inc_elem)
	dmg *= 1.0 + inc / 100.0
	var crit = randf() * 100.0 < st.crit
	if crit: dmg *= 1.8
	e.hp -= dmg
	e.flash = 0.08
	if e.state == "idle": e.state = "chase"
	say_at(e.pos + Vector2(randf_range(-0.2, 0.2), randf_range(-0.2, 0.2)), str(int(ceil(dmg))), Color(1, 0.8, 0.2) if crit else D.ELEMENT_COLORS[el], crit)
	if st.leech > 0:
		p.life = min(st.life, p.life + min(dmg * st.leech / 100.0, st.life * 0.06))
	emit_sound("hit")
	if e.hp <= 0: _kill(e)

# Everyone in the party gets experience and their own loot.
func _kill(e):
	enemies.erase(e)
	add_fx({"kind": "burst", "pos": e.pos, "color": e.color, "t": 0.4, "max": 0.4, "seed": randi()})
	var lv = area.level
	for p in players.values():
		if e.xp > 0: reward.emit(p.id, "xp", e.xp)
		for i in 2:
			p.flasks[i] = min(3.0, p.flasks[i] + (1.0 if e.boss else (0.6 if e.rare else 0.12)))
		if e.rare or e.boss: trigger_charm(p, "elite")
		if randf() < 0.4 or e.rare or e.boss:
			_drop({"gold": int(randi_range(2, 6) * (1 + lv * 0.5) * (8 if e.boss else 1)), "owner": p.id}, e.pos)
		var count = 0
		if e.boss: count = 4
		elif e.rare: count = 2
		elif randf() < 0.11: count = 1
		for i in count:
			var rar = -1
			if e.boss and i == 0: rar = 3 if randf() < 0.4 else 2
			_drop({"item": Hero.roll_item(lv + (1 if e.boss else 0), p.hero.st.rarity + (1.0 if e.rare or e.boss else 0.0), "", rar), "owner": p.id}, e.pos)
	if "Volatile" in e.mods:
		zones.append({"pos": e.pos, "radius": 2.0, "delay": 1.1, "total": 1.1, "dur": 0.0, "blast": true, "dmg": e.dmg * 1.5, "el": "fire", "hostile": true})
	if e.boss:
		boss = null
		enemies.clear()
		shots.clear()
		zones = zones.filter(func(z): return not z.hostile)
		portal = e.pos
		boss_killed.emit(area_id)

func _drop(d, at):
	var spot = at + Vector2.from_angle(randf() * TAU) * randf_range(0.2, 1.4)
	d.pos = spot if not solid(spot) else at
	next_id += 1
	d.id = next_id
	drops.append(d)

func item_near(p):
	var best = null
	var bd = 1.8
	for d in drops:
		if d.has("item") and d.owner == p.id and d.pos.distance_to(p.pos) < bd:
			best = d; bd = d.pos.distance_to(p.pos)
	return best

func pick_up(p):
	var d = item_near(p)
	if d == null or p.hero.bag.size() >= Hero.BAG_SIZE: return
	drops.erase(d)
	reward.emit(p.id, "item", d.item)

# ---------- damage to players ----------
func trigger_charm(p, trigger):
	var hero = p.hero
	for s in ["charm1", "charm2", "charm3"]:
		if not hero.gear.has(s): continue
		var key = hero.gear[s].type
		var c = D.CHARMS[key]
		if c.trigger != trigger or p.charm_cd.get(s, 0.0) > 0.0: continue
		p.charm_cd[s] = c.cd
		say_at(p.pos, c.name, Color(0.6, 1.0, 0.8))
		match key:
			"ember", "frost", "storm", "venom": p.immune[trigger] = c.dur
			"stone": p.buffs.append({"stats": {"guard": 0.5}, "t": c.dur, "name": c.name, "color": Color.SLATE_GRAY})
			"mercy": p.life = min(hero.st.life, p.life + hero.st.life * 0.3)
			"fury": p.buffs.append({"stats": {"dmg": 0.4}, "t": c.dur, "name": c.name, "color": Color.ORANGE_RED})
			"gale": p.buffs.append({"stats": {"move": 0.3}, "t": c.dur, "name": c.name, "color": Color.LIGHT_GREEN})

func hurt(p, amount, el):
	if p.down or p.dodge_t > 0.0: return
	var st = p.hero.st
	if el != "phys":
		trigger_charm(p, el)
		if p.immune.get(el, 0.0) > 0.0: return
	if randf() * 100.0 < st.block:
		say_at(p.pos, "Block", Color(0.8, 0.8, 0.8))
		return
	if el == "phys":
		var armor = st.armor * (1.0 + p.buff_value("armor"))
		amount *= 1.0 - min(0.75, armor / (armor + 10.0 * amount))
	else:
		amount *= 1.0 - st["res_" + el] / 100.0
	if amount > st.life * 0.15: trigger_charm(p, "bighit")
	amount *= 1.0 - p.buff_value("guard")
	p.life -= amount
	if p == local: shake = max(shake, 0.12)
	say_at(p.pos, str(int(ceil(amount))), Color(1, 0.3, 0.25))
	emit_sound("hurt")
	if p.life > 0 and p.life < st.life * 0.35: trigger_charm(p, "lowlife")
	if p.life <= 0:
		p.life = 0
		p.down = true
		p.revive = 0.0
		if players.values().all(func(o): return o.down): wiped.emit()
		else: message.emit(p.hero.char_name + " is down! Stand beside them to revive.", Color(1, 0.5, 0.4))

func _hurt_around(at, radius, amount, el):
	for p in players.values():
		if p.pos.distance_to(at) < radius: hurt(p, amount, el)

# ---------- update ----------
func tick_visuals(dt):
	time += dt
	shake = max(0.0, shake - dt)
	for t in texts: t.t -= dt
	texts = texts.filter(func(t): return t.t > 0)
	for f in fx: f.t -= dt
	fx = fx.filter(func(f): return f.t > 0)
	for p in players.values():
		p.swing = max(0.0, p.swing - dt)

# Movement and dodging for one player. A joined player runs this for themselves,
# so walking feels instant even with a slow connection.
func move_player(p, dt, move):
	p.dodge_cd = max(0.0, p.dodge_cd - dt)
	p.moving = false
	if p.down: return
	if p.dodge_t > 0.0:
		p.dodge_t -= dt
		if p.dodge_t > 0.0: p.pos = slide(p.pos, p.dodge_dir * 11.0 * dt, 0.3)
		p.moving = true
	elif move.length() > 0.1:
		p.pos = slide(p.pos, move.normalized() * p.hero.st.move * (1.0 + p.buff_value("move")) * dt, 0.3)
		p.facing = move.normalized()
		p.moving = true

func _update_player(p, dt):
	var st = p.hero.st
	for i in p.cds.size(): p.cds[i] = max(0.0, p.cds[i] - dt)
	for k in p.charm_cd: p.charm_cd[k] = max(0.0, p.charm_cd[k] - dt)
	for k in p.immune: p.immune[k] = max(0.0, p.immune[k] - dt)
	for b in p.buffs: b.t -= dt
	p.buffs = p.buffs.filter(func(b): return b.t > 0)
	if p.down:
		var helper = players.values().any(func(o): return o != p and not o.down and o.pos.distance_to(p.pos) < 1.6)
		p.revive = p.revive + dt if helper else 0.0
		if p.revive >= 2.5:
			p.down = false
			p.life = st.life * 0.4
			say_at(p.pos, "Revived", Color(0.6, 1.0, 0.6), true)
		return
	p.life = min(st.life, p.life + st.regen * dt)
	p.mana = min(st.mana, p.mana + st.mregen * dt)
	for i in 2:
		if p.flask_heal[i] > 0.0:
			var step = min(dt, p.flask_heal[i])
			p.flask_heal[i] -= step
			if i == 0: p.life = min(st.life, p.life + st.life * 0.5 * step / 1.2)
			else: p.mana = min(st.mana, p.mana + st.mana * 0.6 * step / 1.2)
	for d in drops.duplicate():
		if d.has("gold") and d.owner == p.id and d.pos.distance_to(p.pos) < 1.3:
			say_at(d.pos, "+%d gold" % d.gold, Color(1, 0.85, 0.3))
			drops.erase(d)
			reward.emit(p.id, "gold", d.gold)
			emit_sound("pickup")

func update(dt):
	tick_visuals(dt)
	for p in players.values():
		_update_player(p, dt)
	for e in enemies.duplicate():
		_update_enemy(e, dt)
	_update_shots(dt)
	_update_zones(dt)

func _enemy_shot(from, dir, speed, dmg, el, r = 0.22, life_t = 3.0):
	shots.append({"pos": from, "vel": dir * speed, "dmg": dmg, "el": el, "hostile": true, "r": r, "life": life_t})

func _update_enemy(e, dt):
	e.flash = max(0.0, e.flash - dt)
	if e.frozen > 0.0:
		e.frozen -= dt
		return
	var tp = nearest_player(e.pos)
	if tp == null: return
	var to = tp.pos - e.pos
	var dist = to.length()
	var dir = to / max(dist, 0.001)
	if e.state == "idle":
		if dist < (11.0 if e.boss else 9.0) and sees(e.pos, tp.pos):
			e.state = "chase"
			if e.boss: emit_sound("boss")
		return
	e.cd -= dt
	if e.state == "charge":
		e.t -= dt
		var before = e.pos
		e.pos = slide(e.pos, e.dir * 13.0 * dt, e.r)
		for o in players.values():
			if e.pos.distance_to(o.pos) < e.r + 0.4 and not e.get("struck", false):
				e.struck = true
				hurt(o, e.dmg * 1.3, e.el)
		if e.t <= 0.0 or before.distance_to(e.pos) < 0.02: e.state = "chase"
		return
	if e.state == "windup":
		e.t -= dt
		if e.t <= 0.0:
			e.state = "charge"; e.t = 0.55; e.struck = false
		return
	if e.boss:
		_update_boss(e, dt, dist, dir, tp)
		return
	var step = e.speed * dt
	if e.state == "melee":  # short wind-up before a hit, so you can step away
		e.t -= dt
		if e.t <= 0.0:
			if dist < e.r + 1.0: hurt(tp, e.dmg, e.el)
			e.state = "chase"
		return
	match e.ai:
		"melee", "brute":
			if dist < e.r + 0.65:
				if e.cd <= 0.0:
					e.state = "melee"; e.t = 0.6 if e.ai == "brute" else 0.35; e.cd = 1.5
			else: _walk(e, dir * step)
		"ranged":
			if dist > 6.5 or not sees(e.pos, tp.pos): _walk(e, dir * step)
			elif dist < 3.0: _walk(e, -dir * step * 0.7)
			if e.cd <= 0.0 and dist < 9.0 and sees(e.pos, tp.pos):
				_enemy_shot(e.pos, dir, 6.5, e.dmg, e.el)
				e.cd = randf_range(1.8, 2.6)
		"charger":
			if e.cd <= 0.0 and dist < 6.0 and dist > 2.0:
				e.state = "windup"; e.t = 0.5; e.dir = dir; e.cd = 3.5
			elif dist < e.r + 0.65:
				if e.cd <= 2.0:
					e.state = "melee"; e.t = 0.3; e.cd = 3.2
			else: _walk(e, dir * step)
		"bomber":
			if dist < 1.2:
				zones.append({"pos": e.pos, "radius": 2.0, "delay": 0.8, "total": 0.8, "dur": 0.0, "blast": true, "dmg": e.dmg, "el": e.el, "hostile": true})
				e.hp = 0
				enemies.erase(e)
			else: _walk(e, dir * step)

func _walk(e, delta):
	var p = slide(e.pos, delta, e.r)
	if p.distance_to(e.pos) < delta.length() * 0.3:  # stuck on a corner: sidestep
		p = slide(e.pos, delta.rotated(1.4 if int(e.cd * 0.5) % 2 == 0 else -1.4), e.r)
	for o in enemies:
		if o != e and not o.boss:
			var d = p - o.pos
			var min_d = (e.r + o.r) * 0.8
			if d.length_squared() < min_d * min_d and d.length_squared() > 0.0001:
				p = slide(p, d.normalized() * 0.02, e.r)
	e.pos = p

func _update_boss(e, dt, dist, dir, tp):
	var b = D.BOSSES[e.type]
	if not e.enraged and e.hp < e.max * 0.5:
		e.enraged = true
		e.speed *= 1.2
		message.emit(e.name + " is enraged!", Color(1, 0.4, 0.3))
		emit_sound("boss")
	if e.spin > 0.0:  # spiral in progress
		var before = e.spin
		e.spin -= dt
		if int(before / 0.09) != int(e.spin / 0.09):
			for k in 3:
				_enemy_shot(e.pos, Vector2.from_angle(e.spin * 2.6 + TAU * k / 3.0), 5.5, e.dmg * 0.6, e.el)
	if dist > e.r + 1.0: e.pos = slide(e.pos, dir * e.speed * dt, e.r)
	elif e.t <= 0.0:
		hurt(tp, e.dmg * 0.7, "phys")
		e.t = 1.3
	e.t -= dt
	if e.cd > 0.0 or e.spin > 0.0: return
	var moves = b.moves.duplicate()
	if e.enraged: moves.append_array(b.enrage)
	moves.erase(e.last)
	var m = moves[randi() % moves.size()]
	e.last = m
	e.cd = 1.7 if e.enraged else 2.4
	# aim each special attack at a random standing player
	var alive = players.values().filter(func(o): return not o.down)
	if alive.is_empty(): return
	var victim = alive[randi() % alive.size()]
	boss_move(e, m, (victim.pos - e.pos).normalized(), victim.pos)

func _hostile_blast(p, radius, delay, dmg, el):
	zones.append({"pos": p, "radius": radius, "delay": delay, "total": delay, "dur": 0.0, "blast": true, "dmg": dmg, "el": el, "hostile": true})

func boss_move(e, m, dir, at):
	var el = e.el
	match m:
		"slam":
			_hostile_blast(at, 2.4, 0.95, e.dmg * 1.6, el)
			if e.enraged:
				for i in 3:
					_hostile_blast(at + Vector2.from_angle(TAU * i / 3.0 + randf()) * 3.5, 1.8, 1.3, e.dmg * 1.2, el)
		"charge":
			e.state = "windup"; e.t = 0.75; e.dir = dir
		"ring":
			var n = 20 if e.enraged else 14
			var off = randf() * TAU
			for i in n:
				_enemy_shot(e.pos, Vector2.from_angle(off + TAU * i / n), 5.0, e.dmg * 0.8, el, 0.25)
		"spiral":
			e.spin = 2.2
		"fan":
			var n = 7 if e.enraged else 5
			for i in n:
				_enemy_shot(e.pos, dir.rotated((i - (n - 1) / 2.0) * 0.22), 8.0, e.dmg * 0.8, el, 0.25)
		"pools":
			for i in 5:
				var p = at if i == 0 else at + Vector2.from_angle(randf() * TAU) * randf_range(2.0, 5.0)
				zones.append({"pos": p, "radius": 1.5, "delay": 0.9, "total": 0.9, "dur": 6.0, "tick": 0.5, "next": 0.0, "dmg": e.dmg * 0.4, "el": el, "hostile": true})
		"summon":
			if enemies.size() < 9:
				for i in 3:
					var p = e.pos + Vector2.from_angle(TAU * i / 3.0) * 2.2
					var mn = make_enemy(D.BOSSES[e.type].minion, p if not solid(p) else e.pos)
					mn.state = "chase"; mn.xp = 0; mn.hp *= 0.6; mn.max = mn.hp
		"blink":
			for i in 12:
				var p = at + Vector2.from_angle(randf() * TAU) * 3.0
				if _fits(p, 0.45):
					add_fx({"kind": "ring", "pos": e.pos, "radius": 1.5, "color": e.color, "t": 0.3, "max": 0.3})
					e.pos = p
					_hostile_blast(p, 2.2, 0.8, e.dmg * 1.3, el)
					break
		"lines":
			var spread = [-0.55, 0.0, 0.55] if e.enraged else [-0.3, 0.0, 0.3]
			for a in spread:
				for i in 9:
					_hostile_blast(e.pos + dir.rotated(a) * (1.5 + i * 1.25), 0.85, 0.6 + i * 0.09, e.dmg * 1.2, el)
		"wave":
			zones.append({"pos": e.pos, "radius": 0.5, "delay": 0.7, "total": 0.7, "dur": 2.2, "wave": true, "gap": dir.angle() + randf_range(-1.6, 1.6), "dmg": e.dmg * 1.2, "el": el, "hostile": true, "done": []})

func _update_shots(dt):
	for s in shots.duplicate():
		s.life -= dt
		s.pos += s.vel * dt
		var gone = s.life <= 0.0 or solid(s.pos)
		if s.hostile:
			for p in players.values():
				if not gone and not p.down and p.dodge_t <= 0.0 and s.pos.distance_to(p.pos) < s.r + 0.3:
					hurt(p, s.dmg, s.el)
					gone = true
		elif not gone:
			for e in enemies.duplicate():
				if e.id in s.hit or e.pos.distance_to(s.pos) > e.r + s.r: continue
				s.hit.append(e.id)
				if s.explode <= 0.0: damage_enemy(players.get(s.src), e, s.mult, s.el)
				if s.pierce > 0: s.pierce -= 1
				else:
					gone = true
					break
		if gone:
			if not s.hostile and s.explode > 0.0:
				zones.append(_blast(s.pos - s.vel * dt, s.explode, 0.0, s.mult, s.el, s.src))
			shots.erase(s)

func _update_zones(dt):
	for z in zones.duplicate():
		if z.delay > 0.0:
			z.delay -= dt
			continue
		var color = D.ELEMENT_COLORS[z.el]
		if z.has("blast"):
			add_fx({"kind": "boom", "pos": z.pos, "radius": z.radius, "color": color, "t": 0.3, "max": 0.3})
			if z.hostile:
				_hurt_around(z.pos, z.radius + 0.2, z.dmg, z.el)
			else:
				for e in enemies.duplicate():
					if e.pos.distance_to(z.pos) < z.radius + e.r: damage_enemy(players.get(z.src), e, z.mult, z.el)
			zones.erase(z)
			continue
		z.dur -= dt
		if z.has("wave"):
			z.radius += 6.0 * dt
			for p in players.values():
				var d = p.pos - z.pos
				if not p.id in z.done and abs(d.length() - z.radius) < 0.4 and abs(angle_difference(d.angle(), z.gap)) > 0.55 and p.dodge_t <= 0.0:
					hurt(p, z.dmg, z.el)
					z.done.append(p.id)
		elif z.has("trap"):
			z.arm -= dt
			if z.arm <= 0.0 and enemies.any(func(e): return e.pos.distance_to(z.pos) < 1.4 + e.r):
				zones.append(_blast(z.pos, z.radius, 0.0, z.mult, z.el, z.src))
				z.dur = 0.0
		elif z.has("totem"):
			z.next -= dt
			if z.next <= 0.0:
				for e in enemies:
					if e.pos.distance_to(z.pos) < 9.0 and sees(z.pos, e.pos):
						_fire(z.src, z.pos, (e.pos - z.pos).normalized(), 13.0, z.mult, z.el, {})
						z.next = z.rate
						break
		else:
			z.next -= dt
			if z.next <= 0.0:
				z.next = z.tick
				if z.hostile:
					_hurt_around(z.pos, z.radius, z.dmg, z.el)
				else:
					for e in enemies.duplicate():
						if e.pos.distance_to(z.pos) < z.radius + e.r: damage_enemy(players.get(z.src), e, z.mult, z.el)
					if z.heal > 0.0:
						for p in players.values():
							if not p.down and p.pos.distance_to(z.pos) < z.radius:
								p.life = min(p.hero.st.life, p.life + p.hero.st.life * z.heal)
		if z.dur <= 0.0: zones.erase(z)
