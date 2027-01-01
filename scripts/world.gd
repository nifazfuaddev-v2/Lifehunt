extends RefCounted
# Simulation of one area: map, players, monsters, bosses, skills, loot.
# Solo and hosted games run it in full. A joined player only mirrors it (see sync.gd).
# Positions are in tile units; view.gd turns them into isometric pixels.

const D = preload("res://scripts/data.gd")
const B = preload("res://scripts/build.gd")
const Hero = preload("res://scripts/hero.gd")
const Player = preload("res://scripts/player.gd")
const BAL = preload("res://scripts/balance.gd")
const C = preload("res://scripts/craft.gd")
const Hunt = preload("res://scripts/hunt.gd")
const Terrain = preload("res://scripts/terrain.gd")
const Hubs = preload("res://scripts/hubs.gd")
const Biomes = preload("res://scripts/biomes.gd")
const Q = preload("res://scripts/quests.gd")

signal message(text, color)
signal sound(name)
signal wiped  # every player is down
signal boss_killed(area)
signal reward(peer, kind, value)  # "xp", "gold", "item", "gem" or "part" for one player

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
var props = []  # offering lamps
var time = 0.0
var shake = 0.0
var later = []  # skills a spirit will repeat (Ascetic Heart)
var later_strikes = []  # boss eruptions still to be aimed
var contract = {}  # the Hunt: {"boss", "night", "omens"}
var hunt_time = 0.0
var storm_wait = 6.0
const SAFE_RADIUS = 1.6
const CELL = 34        # size of one region of a map
const GRID = 4         # regions across and down
const CHESTS = ["chest", "rare_chest", "vault_chest"]
const REVEAL = 13      # how far a hunter can see on the map
var sites = []         # region centres, in order of distance from the entrance
var paths = []         # the ways between regions, as lines of points
var decor = []         # terrain pieces: [model, x, y, turn, size]
var decks = []         # bridge boards
var camps = []
var landmark = null    # where the area's great sight stands
var npcs = []          # the people of a hub
var vault_site = -1    # the region walled round a reliquary
var far_sites = []     # dead ends off the main way: where the best things hide
var last_point = -1    # prop index of the checkpoint the party last used
var seen = PackedByteArray()  # map explored on this computer
var map_image: Image
var map_rev = 0
var _last_reveal = Vector2i(-99, -99)

func setup(id):
	area_id = id
	is_town = id in Hubs.IDS
	if is_town:
		area = {"name": Hubs.NAMES[Hubs.act(id)], "level": 1, "floor": Color(0.42, 0.31, 0.2), "wall": Color(0.2, 0.32, 0.16)}
		Hubs.build(self, id)
		npcs = Hubs.people(id)
	else:
		area = Hunt.area_for(contract) if id == "hunt" else D.AREAS[id]
		_generate()
		_populate()
		_settle()

func spawn_point():
	if is_town: return Hubs.SPAWN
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

# Open country: wide regions joined by broad ways. Every area has its own
# arrangement, region shape and surroundings (see biomes.gd).
func _generate():
	W = CELL * GRID + 8; H = W
	grid.resize(W * H)
	grid.fill(0)
	var look: String = area.get("look", area_id)
	var biome = Biomes.of(look)
	var count = area.rooms + 3
	var plan = _arrange(biome.get("shape", "grid"), count)
	var centres: Array = plan[0]
	var links: Array = plan[1]
	# distance of every region from the entrance, along the ways
	var dist = []
	dist.resize(count)
	dist.fill(999)
	dist[0] = 0
	for pass_ in count:
		for l in links:
			dist[l[1]] = mini(dist[l[1]], dist[l[0]] + 1)
			dist[l[0]] = mini(dist[l[0]], dist[l[1]] + 1)
	var order = range(count)
	order.sort_custom(func(a, b): return dist[a] < dist[b] if dist[a] != dist[b] else a < b)
	var lair = order[count - 1]
	var room: String = biome.get("room", "blob")
	for i in count: _region(Vector2(centres[i]), room)
	paths = []
	var wide = {"plain": [6.0, 9.0], "plaza": [4.5, 6.0], "isle": [3.2, 3.8]}.get(room, [4.0, 6.0])
	for l in links:
		var a = Vector2(centres[l[0]])
		var b = Vector2(centres[l[1]])
		var side = (b - a).normalized().orthogonal()
		var bend = 0.0 if room == "plaza" else randf_range(-7.0, 7.0)
		var width = randf_range(wide[0], wide[1])
		var line = []
		var steps = maxi(15, int(a.distance_to(b) / 2.0))
		for i in steps:
			var k = i / float(steps - 1)
			line.append(a.lerp(b, k) + side * sin(k * PI) * bend)
			_blob(line[i], width + (0.0 if room == "plaza" else randf_range(-0.6, 0.8)))
		paths.append(line)
	_blob(Vector2(centres[lair]), 13.0)
	sites = []
	rooms = []
	far_sites = []
	for i in order:
		sites.append(centres[i])
		rooms.append(Rect2i(centres[i] - Vector2i(8, 8), Vector2i(17, 17)))
		var ways = links.filter(func(l): return i in l).size()
		if ways == 1 and i != 0 and i != lair: far_sites.append(sites.size() - 1)
	if far_sites.is_empty(): far_sites = [sites.size() - 2]
	# water or a drop all round, in place of rock
	var around = _outside()
	if around != 0:
		for i in W * H:
			if grid[i] == 0: grid[i] = around
	_add_cover()
	Terrain.dress(self, look)
	_wall_vault()
	_open_ways()
	_seal()

func _outside() -> int:
	var out: String = Biomes.of(area.get("look", area_id)).get("out", "rock")
	return 2 if out in ["sea", "lava"] else 3 if out == "abyss" else 0

# where the regions lie and which are joined. The first is the entrance.
func _arrange(shape: String, count: int) -> Array:
	var mid = Vector2(W, H) / 2.0
	var at: Array = []
	var links: Array = []
	var turn = randf() * TAU
	var jitter = func(p: Vector2) -> Vector2i:
		return Vector2i((p + Vector2(randf_range(-2.5, 2.5), randf_range(-2.5, 2.5))).clamp(Vector2(17, 17), Vector2(W - 17, H - 17)))
	match shape:
		"ring":
			for i in count:
				at.append(jitter.call(mid + Vector2.from_angle(turn + i * TAU / count) * 54.0))
				links.append([i, (i + 1) % count])
		"spiral":
			var r = 58.0
			var a = turn
			for i in count:
				at.append(jitter.call(mid + Vector2.from_angle(a) * r))
				var step = 27.0 / maxf(r, 14.0)
				a += step
				r = maxf(6.0, r - 28.0 * step / TAU)
				if i > 0: links.append([i - 1, i])
		"snake", "lanes":
			var cols = 4 if shape == "snake" else 5
			var rows = 4 if shape == "snake" else 3
			var flip_x = randf() < 0.5
			var flip_y = randf() < 0.5
			var size = Vector2((W - 34.0) / (cols - 1), (H - 34.0) / (rows - 1))
			for i in count:
				var a = i / (cols if shape == "snake" else rows)
				var b = i % (cols if shape == "snake" else rows)
				if a % 2 == 1: b = (cols if shape == "snake" else rows) - 1 - b
				var c = Vector2i(b, a) if shape == "snake" else Vector2i(a, b)
				if flip_x: c.x = cols - 1 - c.x
				if flip_y: c.y = rows - 1 - c.y
				at.append(jitter.call(Vector2(17, 17) + Vector2(c) * size))
				if i > 0: links.append([i - 1, i])
			if shape == "lanes":
				for i in count:
					for j in range(i + 2, count):
						if Vector2(at[i] - at[j]).length() < maxf(size.x, size.y) * 1.15 and randf() < 0.35: links.append([i, j])
		"star":
			at.append(Vector2i(mid))
			for i in count - 1:
				var arm = i % 4
				var k = i / 4
				at.append(jitter.call(mid + Vector2.from_angle(turn + arm * PI / 2.0 + k * 0.16) * [27.0, 46.0, 64.0][k]))
				links.append([0 if k == 0 else i + 1 - 4, i + 1])
			# the entrance is the end of one arm, not the middle
			var far = 1 + ((count - 2) / 4) * 4
			var swap = at[0]
			at[0] = at[far]
			at[far] = swap
			for l in links:
				for e in 2: l[e] = far if l[e] == 0 else (0 if l[e] == far else l[e])
		_:
			var start = Vector2i(randi() % GRID, 0 if randf() < 0.5 else GRID - 1)
			var cells = [start]
			var steps = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
			while cells.size() < count:
				# mostly push on from the newest region, sometimes branch from an older one
				var from = cells.size() - 1 if randf() < 0.6 else randi() % cells.size()
				var free = []
				for d in steps:
					var c = cells[from] + d
					if c.x >= 0 and c.y >= 0 and c.x < GRID and c.y < GRID and not c in cells: free.append(c)
				if free.is_empty(): continue
				links.append([from, cells.size()])
				cells.append(free[randi() % free.size()])
			for i in count:
				for j in range(i + 1, count):
					if abs(cells[i].x - cells[j].x) + abs(cells[i].y - cells[j].y) == 1 and not [i, j] in links and randf() < 0.45:
						links.append([i, j])
			for c in cells: at.append(jitter.call(Vector2(4 + c.x * CELL + CELL / 2, 4 + c.y * CELL + CELL / 2)))
	return [at, links]

# cut one region out of the rock
func _region(at: Vector2, room: String):
	match room:
		"plaza":
			var half = Vector2i(randi_range(11, 13), randi_range(11, 13))
			_cut(Rect2i(Vector2i(at) - half, half * 2))
			for k in 2:
				var h = Vector2i(randi_range(5, 8), randi_range(5, 8))
				var off = Vector2i(Vector2.from_angle(randi() % 4 * PI / 2.0) * 12.0)
				_cut(Rect2i(Vector2i(at) + off - h, h * 2))
		"octagon":
			var r = randf_range(12.0, 14.0)
			for y in range(-int(r), int(r) + 1):
				for x in range(-int(r), int(r) + 1):
					if absf(x) + absf(y) <= r * 1.38: _cut(Rect2i(int(at.x) + x, int(at.y) + y, 1, 1))
		"plain":
			_blob(at, randf_range(14.0, 16.0))
			for k in 6: _blob(at + Vector2.from_angle(randf() * TAU) * randf_range(8.0, 13.0), randf_range(6.0, 9.0))
		"isle":
			_blob(at, randf_range(10.5, 12.0))
			for k in 4: _blob(at + Vector2.from_angle(randf() * TAU) * randf_range(7.0, 10.0), randf_range(3.5, 5.5))
		_:
			_blob(at, randf_range(10.0, 12.5))
			for k in 6: _blob(at + Vector2.from_angle(randf() * TAU) * randf_range(6.0, 11.0), randf_range(4.0, 8.0))

func _cut(r: Rect2i):
	_carve(r.intersection(Rect2i(3, 3, W - 6, H - 6)))

# pockets that cannot be walked to are filled in
# a ring wall with four ways in, round a region off the main road
func _wall_vault():
	vault_site = -1
	if not Q.VAULTS.has(area_id) or not contract.is_empty(): return
	vault_site = far_sites[randi() % far_sites.size()] if not far_sites.is_empty() else sites.size() - 3
	var c = Vector2(sites[vault_site]) + Vector2(0.5, 0.5)
	for y in range(-8, 9):
		for x in range(-8, 9):
			var q = Vector2i(int(c.x) + x, int(c.y) + y)
			if q.x < 1 or q.y < 1 or q.x >= W - 1 or q.y >= H - 1: continue
			var off = Vector2(q.x + 0.5, q.y + 0.5) - c
			if absf(off.length() - 6.0) > 0.75 or minf(absf(off.x), absf(off.y)) < 2.0: continue
			if grid[q.y * W + q.x] == 1: grid[q.y * W + q.x] = 0
	for i in 4:
		var at = c + Vector2.from_angle(PI * 0.25 + i * PI * 0.5) * 3.0
		decor.append(["obelisk", at.x, at.y, 0.0, 0.8])

func _place_vault():
	if vault_site < 0: return
	var p = _near(Vector2(sites[vault_site]) + Vector2(0.5, 0.5), 0.6)
	var types = area.monsters
	var k = make_enemy(types[randi() % types.size()], _near(p + Vector2(0, 2.0), 1.5), true)
	var b = D.BEASTS[area_id]
	k.name = Q.VAULTS[area_id]
	k.beast = true
	k.keeper = true
	if k.ai == "bomber": k.ai = "brute"
	k.moves = b.moves
	k.r *= 1.5
	k.hp *= BAL.BEAST_LIFE * 0.8
	k.max = k.hp
	k.dmg *= 1.25
	k.xp *= 8
	for j in 4: make_enemy(types[randi() % types.size()], _near(p, 4.0))
	props.append({"pos": p, "kind": "vault_chest", "used": false, "keeper": k.id})

# whatever was built, the ways between regions stay open
func _open_ways():
	for line in paths:
		for i in line.size() - 1:
			var n = int(ceil(line[i].distance_to(line[i + 1]) * 3.0)) + 1
			for k in n + 1:
				var at: Vector2 = line[i].lerp(line[i + 1], float(k) / n)
				for d in [Vector2(0, 0), Vector2(0.7, 0), Vector2(-0.7, 0), Vector2(0, 0.7), Vector2(0, -0.7)]:
					var q = Vector2i(at + d)
					if q.x > 0 and q.y > 0 and q.x < W - 1 and q.y < H - 1: grid[q.y * W + q.x] = 1

# nothing may be left standing in rock or water
func _settle():
	for e in enemies:
		if solid(e.pos): e.pos = _floor_near(e.pos)
	for l in props:
		if solid(l.pos): l.pos = _floor_near(l.pos)

func _floor_near(p: Vector2) -> Vector2:
	for r in range(1, 30):
		for i in r * 8:
			var q = (p + Vector2.from_angle(i * TAU / (r * 8)) * r * 0.5).floor() + Vector2(0.5, 0.5)
			if not solid(q): return q
	return spawn_point()

func _seal():
	var reach = PackedByteArray()
	reach.resize(W * H)
	var todo = [sites[0].y * W + sites[0].x]
	reach[todo[0]] = 1
	while not todo.is_empty():
		var c = todo.pop_back()
		for n in [c - 1, c + 1, c - W, c + W]:
			if grid[n] == 1 and reach[n] == 0:
				reach[n] = 1
				todo.append(n)
	for i in W * H:
		if grid[i] == 1 and reach[i] == 0: grid[i] = _outside()

func _blob(at, radius):
	var r = int(ceil(radius))
	for y in range(maxi(3, int(at.y) - r), mini(H - 3, int(at.y) + r + 1)):
		for x in range(maxi(3, int(at.x) - r), mini(W - 3, int(at.x) + r + 1)):
			if Vector2(x + 0.5, y + 0.5).distance_to(at) <= radius: grid[y * W + x] = 1

# clumps of rock and ruin. Each keeps clear floor all round, so nothing is ever cut off.
func _add_cover():
	var tries = sites.size() * 60
	var placed = 0
	while tries > 0 and placed < sites.size() * (2 if _outside() != 0 else 4):
		tries -= 1
		var at = Vector2i(randi_range(6, W - 7), randi_range(6, H - 7))
		if grid[at.y * W + at.x] == 0: continue
		# keep the middle of every region, and the whole lair, clear
		if sites.any(func(s): return Vector2(at).distance_to(Vector2(s)) < 6.0) or Vector2(at).distance_to(Vector2(sites.back())) < 12.0: continue
		var radius = randf_range(0.6, 2.4)
		var room = int(ceil(radius)) + 2
		var clear = true
		for y in range(-room, room + 1):
			for x in range(-room, room + 1):
				if solid(Vector2(at.x + x + 0.5, at.y + y + 0.5)): clear = false
		if not clear: continue
		for y in range(-3, 4):
			for x in range(-3, 4):
				if Vector2(x, y).length() + randf_range(-0.5, 0.5) <= radius: grid[(at.y + y) * W + at.x + x] = _outside()
		placed += 1

# a free spot somewhere in the open, at least `away` from each of the given points
func _wild_spot(away: Array, gap: float):
	for i in 200:
		var p = Vector2(randf_range(4, W - 4), randf_range(4, H - 4))
		if solid(p) or not _fits(p, 0.6): continue
		if away.all(func(q): return p.distance_to(q) >= gap): return p
	return null

func _near(spot: Vector2, spread: float):
	for i in 20:
		var p = spot + Vector2.from_angle(randf() * TAU) * randf_range(0.5, spread)
		if not solid(p) and _fits(p, 0.45) and sees(spot, p): return p
	return spot

func _open_spot(r):
	for i in 40:
		var p = Vector2(randf_range(r.position.x + 1, r.end.x - 1), randf_range(r.position.y + 1, r.end.y - 1))
		# sample close enough that a one-tile pillar cannot slip between the points
		if not solid(p) and _fits(p, 0.45): return p
	return Vector2(r.get_center()) + Vector2(0.5, 0.5)

func solid(p):
	var x = int(floor(p.x)); var y = int(floor(p.y))
	if x < 0 or y < 0 or x >= W or y >= H: return true
	return grid[y * W + x] != 1

# rock stops sight and arrows; water, drops and things standing about do not
# the townsperson standing within reach
func npc_near(p):
	var best = null
	var d = 2.0
	for n in npcs:
		var here = p.pos.distance_to(n.pos)
		if here < d:
			d = here
			best = n
	return best

func opaque(p):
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
		if opaque(a.lerp(b, float(i) / n)): return false
	return true

# ---------- monsters ----------
func _power(level):
	return 1.0 + 0.42 * (level - 1)

# experience keeps hunters close to the level of where they are hunting
static func xp_share(hero_level, area_level):
	var diff = hero_level - area_level
	if diff > 1: return max(0.03, 1.0 - BAL.XP_ABOVE * (diff - 1))
	if diff < -1: return min(2.0, 1.0 + BAL.XP_BELOW * (-diff - 1))
	return 1.0

# later acts need far more experience per level
func _xp_rate():
	return 1.0 + max(0, area.level - 13) * 0.3

func make_enemy(type, p, rare = false):
	var m = D.MONSTERS[type]
	var hp = m.hp * _power(area.level) * BAL.ENEMY_LIFE * BAL.late(area.level, BAL.LATE_LIFE)
	next_id += 1
	var e = {"id": next_id, "type": type, "name": m.name, "ai": m.ai, "pos": p, "r": m.r, "hp": hp, "max": hp,
		"dmg": m.dmg * (1.0 + 0.12 * (area.level - 1)) * BAL.ENEMY_DAMAGE * BAL.late(area.level, BAL.LATE_DAMAGE), "speed": m.speed * randf_range(0.9, 1.1), "color": m.color, "el": m.el,
		"cd": randf_range(0.5, 1.5), "state": "idle", "t": 0.0, "dir": Vector2(), "frozen": 0.0, "flash": 0.0, "burn": 0.0, "burn_t": 0.0, "venom": 0.0, "venom_t": 0.0, "chill": 0.0, "shock": 0.0, "src": 0, "ail": 0,
		"rare": rare, "boss": false, "mods": [], "xp": int((5 + area.level * 3) * m.hp / 22.0 * BAL.XP * BAL.CROWD_XP * _xp_rate()),
		"beast": false, "stag": 0.0, "tough": 1.0, "broken": 0.0, "moves": [], "sig": 2.0, "enraged": false, "dash": 0.55, "ward": 0.0}
	if rare:
		var mods = ["Hasty", "Mighty", "Tough", "Frostbound", "Volatile", "Splitting", "Stormbound", "Vampiric"]
		mods.shuffle()
		e.mods = mods.slice(0, 2)
		e.hp *= 3.5; e.xp *= 5; e.r *= 1.25
		if "Hasty" in e.mods: e.speed *= 1.4
		if "Mighty" in e.mods: e.dmg *= 1.5
		if "Tough" in e.mods: e.hp *= 1.6
		if "Frostbound" in e.mods: e.el = "cold"
	e.hp *= area.get("hp_k", 1.0)
	e.dmg *= area.get("dmg_k", 1.0)
	if omen("blood"): e.dmg *= 1.3
	if omen("hide"): e.hp *= 1.4
	if omen("swift"): e.speed *= 1.25
	if omen("fire") and not "Volatile" in e.mods: e.mods = e.mods + ["Volatile"]
	e.hp *= _crowd()
	e.max = e.hp
	enemies.append(e)
	return e

func omen(id):
	return id in contract.get("omens", [])

func _populate():
	var types = area.monsters
	var extra = 2 if omen("pack") else 0
	var heart = []
	for i in range(1, rooms.size() - 1):
		var spot = _open_spot(rooms[i])
		heart.append(spot)
		_pack(spot, randi_range(6, 8) + extra, 6.0, types)
	# roaming packs in the open country between
	var lair = Vector2(sites.back())
	var avoid = [Vector2(sites[0]), Vector2(sites[0]), lair] + heart
	for i in area.rooms * 2:
		var spot = _wild_spot(avoid, 11.0)
		if spot == null or spot.distance_to(Vector2(sites[0])) < 15.0: continue
		avoid.append(spot)
		_pack(spot, randi_range(3, 5) + extra, 3.5, types)
	for c in camps:  # someone keeps each fire
		_pack(_near(c + Vector2(1.4, 1.4), 1.5), randi_range(3, 4) + extra, 3.0, types)
	_place_points()
	_place_chests()
	_place_vault()
	if contract.is_empty():
		_place_events()
		_spawn_boss()
	else:
		_place_tracks()

func _pack(spot, n, spread, types):
	for j in n:
		make_enemy(types[randi() % types.size()], _near(spot, spread), (j == 0 and randf() < 0.28) or (omen("pack") and randf() < 0.18))

# the waypoint at the entrance, and checkpoints spread along the way
func _place_points():
	var door = spawn_point()
	props = [{"pos": _near(door + Vector2(-1.5, -0.8), 0.6), "kind": "waypoint", "used": true}]
	var picks = []
	var i = 2
	while i < sites.size() - 2:
		picks.append(i)
		i += 2
	picks.append(sites.size() - 2)  # the last one before the lair
	var done = []
	for s in picks:
		if s in done or s == vault_site: continue
		done.append(s)
		props.append({"pos": _near(Vector2(sites[s]) + Vector2(0.5, 0.5), 2.5), "kind": "checkpoint", "used": false})

# common chests lie about; rare ones sit in dead ends under guard
func _place_chests():
	var taken = [Vector2(sites[0]), Vector2(sites.back())]
	if vault_site >= 0: taken.append(Vector2(sites[vault_site]))  # nothing shares the reliquary
	for i in 10:
		var p = _wild_spot(taken, 14.0)
		if p == null: continue
		taken.append(p)
		props.append({"pos": p, "kind": "chest", "used": false})
	var dens = far_sites.filter(func(s): return s != vault_site)
	dens.shuffle()
	for s in dens.slice(0, 2 if randf() < 0.4 else 1):
		var p = _near(Vector2(sites[s]) + Vector2(0.5, 0.5), 4.0)
		props.append({"pos": p, "kind": "rare_chest", "used": false})
		make_enemy(area.monsters[randi() % area.monsters.size()], _near(p, 3.0), true)
		for j in 3: make_enemy(area.monsters[randi() % area.monsters.size()], _near(p, 4.0))

# ---------- waypoints, checkpoints, chests ----------
# index of the waypoint or lit checkpoint the player stands at, or -1
func point_near(p):
	for i in props.size():
		var l = props[i]
		if l.kind in ["waypoint", "checkpoint"] and l.used and l.pos.distance_to(p.pos) < 3.3: return i
	return -1

func warp(p, i):
	if p.down or point_near(p) < 0 or i < 0 or i >= props.size(): return false
	if not props[i].kind in ["waypoint", "checkpoint"] or not props[i].used: return false
	_put(p, props[i].pos)
	last_point = i
	add_fx({"kind": "ring", "pos": p.pos, "radius": 1.6, "color": Color(0.4, 0.75, 1.0), "t": 0.4, "max": 0.4})
	emit_sound("dodge")
	return true

func _put(p, at):
	var spot = at + Vector2(0.9, 0.9)
	if solid(spot) or not _fits(spot, 0.3): spot = at
	p.pos = spot
	p.seq += 1
	p.dodge_t = 0.0

# after a fall: everyone stands again at the last checkpoint, and the boss recovers
func rise():
	var at = props[last_point].pos if last_point >= 0 else spawn_point()
	for p in players.values():
		p.refill()
		_put(p, at)
	shots.clear()
	later.clear()
	later_strikes.clear()
	zones = zones.filter(func(z): return not z.hostile)
	for e in enemies:
		e.state = "idle"
		if e.boss:
			e.hp = e.max
			e.pos = Vector2(rooms.back().get_center()) + Vector2(0.5, 0.5)
			e.speed = D.BOSSES[e.type].speed
			e.enraged = false; e.desperate = false
			e.stag = 0.0; e.broken = 0.0; e.spin = 0.0

func chest_near(p):
	var best = null
	var reach = 1.9
	for l in props:
		if l.kind in CHESTS and not l.used and l.pos.distance_to(p.pos) < reach:
			best = l
			reach = l.pos.distance_to(p.pos)
	return best

# a chest opens once, and holds something for everyone
func open_chest(p):
	var l = chest_near(p)
	if p.down or l == null: return
	var vault = l.kind == "vault_chest"
	if vault and enemies.any(func(e): return e.id == l.keeper):
		say_at(l.pos, "Its keeper still lives", Color(1.0, 0.6, 0.4), true)
		return
	l.used = true
	var rare = l.kind != "chest"
	var lv = area.level
	for q in players.values():
		_drop({"gold": int(randi_range(5, 10) * (1 + lv * 0.5) * (3 if rare else 1)), "owner": q.id}, l.pos)
		var count = 3 if rare else 1 + int(randf() < 0.35)
		for i in count:
			var rar = -1
			if rare and i == 0: rar = 2
			_drop({"item": Hero.roll_item(lv + (1 if rare else 0), q.hero.st.rarity + (0.6 if rare else 0.0), "", rar), "owner": q.id}, l.pos)
		if rare:
			for k in C.PARTS: reward.emit(q.id, "part", [k, 1])
			if not vault and randf() < BAL.GEM_CHEST: reward.emit(q.id, "gem", 1)
		if vault:
			var name = Q.from("vault", area_id)
			if name != "" and randf() < BAL.UNIQUE_VAULT: _drop({"item": Hero.unique_item(name, lv + 1), "owner": q.id}, l.pos)
			reward.emit(q.id, "quest", ["vault", area_id])
	add_fx({"kind": "ring", "pos": l.pos, "radius": 1.8 if rare else 1.1, "color": Color(1.0, 0.8, 0.3), "t": 0.5, "max": 0.5})
	emit_sound("drop" if rare else "pickup")

# remember the ground around this spot, for the map
func reveal(at: Vector2):
	var c = Vector2i(at)
	if map_image == null:
		seen.resize(W * H)
		map_image = Image.create(W, H, false, Image.FORMAT_RGBA8)
	if c == _last_reveal: return
	_last_reveal = c
	for y in range(maxi(1, c.y - REVEAL), mini(H - 1, c.y + REVEAL + 1)):
		for x in range(maxi(1, c.x - REVEAL), mini(W - 1, c.x + REVEAL + 1)):
			if seen[y * W + x] == 1 or (x - c.x) * (x - c.x) + (y - c.y) * (y - c.y) > REVEAL * REVEAL: continue
			seen[y * W + x] = 1
			var g = grid[y * W + x]
			if g == 1: map_image.set_pixel(x, y, Color(0.52, 0.48, 0.42, 0.85))
			elif g == 2: map_image.set_pixel(x, y, Color(0.2, 0.38, 0.55, 0.9))
			elif g == 3: map_image.set_pixel(x, y, Color(0.1, 0.08, 0.13, 0.9))
			elif g == 4: map_image.set_pixel(x, y, Color(0.3, 0.29, 0.22, 0.9))
			elif grid[y * W + x - 1] != 0 or grid[y * W + x + 1] != 0 or grid[(y - 1) * W + x] != 0 or grid[(y + 1) * W + x] != 0:
				map_image.set_pixel(x, y, Color(0.9, 0.82, 0.62, 0.95))
	map_rev += 1

func _spawn_boss():
	var b = D.BOSSES[area.boss]
	var at = Vector2(rooms.back().get_center()) + Vector2(0.5, 0.5)
	next_id += 1
	boss = {"id": next_id, "type": area.boss, "name": b.name, "ai": "boss", "pos": at, "r": b.r, "hp": b.hp * BAL.BOSS_LIFE * BAL.late(area.level, BAL.LATE_LIFE), "max": b.hp * BAL.BOSS_LIFE * BAL.late(area.level, BAL.LATE_LIFE), "dmg": b.dmg * BAL.ENEMY_DAMAGE * BAL.late(area.level, BAL.LATE_DAMAGE),
		"speed": b.speed, "color": b.color, "el": b.el, "cd": 2.0, "state": "idle", "t": 0.0, "dir": Vector2(), "frozen": 0.0,
		"flash": 0.0, "burn": 0.0, "burn_t": 0.0, "venom": 0.0, "venom_t": 0.0, "chill": 0.0, "shock": 0.0, "src": 0, "ail": 0, "rare": false, "boss": true, "mods": [], "xp": int((80 + area.level * 30) * BAL.XP * _xp_rate()), "enraged": false, "desperate": false, "last": "", "spin": 0.0,
		"beast": false, "stag": 0.0, "tough": 1.0, "broken": 0.0, "extra": []}
	if not contract.is_empty():
		var night = contract.night
		boss.hp = BAL.HUNT_QUARRY_LIFE * _power(area.level) / _power(57) * (1.0 + 0.1 * (night - 1)) * BAL.BOSS_LIFE
		boss.dmg = D.BOSSES["mashan"].dmg * (1.0 + 0.05 * (night - 1)) * BAL.ENEMY_DAMAGE
		if omen("blood"): boss.dmg *= 1.3
		if omen("hide"): boss.hp *= 1.4
		if omen("swift"): boss.speed *= 1.25
		var tricks = Hunt.TRICKS.filter(func(t): return not t in b.moves)
		tricks.shuffle()
		boss.extra = tricks.slice(0, 3 if omen("cunning") else 1)
		boss.name = "Quarry: " + b.name
	boss.hp *= _crowd()
	boss.max = boss.hp
	enemies.append(boss)

# three tracks, each watched over by a rare monster, and a lamp
func _place_tracks():
	var middle = range(1, rooms.size() - 1)
	middle.shuffle()
	for i in Hunt.TRACKS:
		var r = rooms[middle[i % middle.size()]]
		var at = _open_spot(r)
		props.append({"pos": at, "kind": "track", "used": false})
		make_enemy(area.monsters[randi() % area.monsters.size()], _open_spot(r), true)
	props.append({"pos": _open_spot(rooms[middle[Hunt.TRACKS % middle.size()]]), "kind": ["might", "wind", "haste", "stone"][randi() % 4], "used": false})

func tracks_found():
	return props.filter(func(l): return l.kind == "track" and l.used).size()

func _find_track(l, p):
	l.used = true
	var n = tracks_found()
	say_at(p.pos, "Track %d of %d" % [n, Hunt.TRACKS], Color(0.75, 0.9, 1.0), true)
	emit_sound("level")
	if n < Hunt.TRACKS: return
	_spawn_boss()
	message.emit("The quarry shows itself at the far end of the hunting ground", Color(1.0, 0.6, 0.4))
	emit_sound("boss")

# the night itself: the clock, and the storm omen
func _update_hunt(dt):
	if portal != null: return
	hunt_time += dt
	if not omen("storm"): return
	storm_wait -= dt
	if storm_wait > 0.0: return
	storm_wait = 4.0
	for p in players.values():
		if not p.down: _hostile_blast(p.pos, 1.5, 1.0, D.BOSSES["mashan"].dmg * 0.8 * (1.0 + 0.04 * contract.night), "light")

# one Marked Beast and one offering lamp somewhere along the way
func _place_events():
	var middle = range(1, rooms.size() - 1)
	middle.shuffle()
	if middle.is_empty(): return
	var b = D.BEASTS[area_id]
	var e = make_enemy(b.type, _open_spot(rooms[middle[0]]))
	e.name = b.name
	e.beast = true
	if e.ai == "bomber": e.ai = "brute"  # a Marked Beast must not blow itself up
	e.rare = true
	e.moves = b.moves
	e.r *= 1.6
	e.speed *= 1.1
	e.hp *= BAL.BEAST_LIFE
	e.max = e.hp
	e.dmg *= 1.3
	e.xp *= 10
	var lamp_room = rooms[middle[1 % middle.size()]]
	props.append({"pos": _open_spot(lamp_room), "kind": ["might", "wind", "haste", "stone"][randi() % 4], "used": false})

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
	p.dodge_cd = 0.75 * (1.0 - min(60, p.hero.st.dodge_cdr) / 100.0)
	emit_sound("dodge")

# slot 0 = basic attack, 1..4 = class skills
# echo = true when a spirit repeats a skill: no cost, no cooldown, half strength
func cast(p, slot, target, echo = false):
	if p.down or is_town: return false
	if not echo and (p.cds[slot] > 0.0 or p.dodge_t > 0.0): return false
	var hero = p.hero
	var st = hero.st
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
			_arc(p, aim, 1.8 + w.get("reach", 0.0), 1.8, 1.0, basic_el, "")
		else:
			_fire(p.id, p.pos, aim, 14.0, 1.0, basic_el, {})
		emit_sound("swing")
		return true
	if not hero.skill_unlocked(slot - 1): return false
	var s = D.SKILLS[hero.skill_in(slot - 1)]
	var hearts = hero.hearts_in(slot - 1)
	var h = ",".join(hearts)  # travels with every hit this cast makes
	var by_life = "ravenous" in hearts
	if not echo and by_life and p.life <= s.cost * 1.2: return false
	if not echo and not by_life and p.mana < s.cost:
		if not texts.any(func(t): return t.text == "No mana" and t.pos.distance_to(p.pos) < 1.0): say_at(p.pos, "No mana", Color(0.4, 0.6, 1.0))
		p.cds[slot] = 0.3
		return false
	if not echo:
		if by_life: p.life -= s.cost
		else: p.mana -= s.cost
		p.cds[slot] = s.cd * (1.0 - st.cdr / 100.0) / (st.speed * (1.0 + p.buff_value("speed")))
	p.facing = aim
	p.swing = 0.2
	var el = s.el
	var mult = s.get("mult", 1.0)
	if echo: mult *= 0.5
	if "ravenous" in hearts: mult *= 1.7
	if "demon" in hearts: mult *= 1.3
	if "outlaw" in hearts: mult *= 0.8
	if not echo and "outlaw" in hearts: p.cds[slot] *= 0.65
	if s.kind in ["trap", "totem", "mines"]: mult *= 1.0 + st.deploy_dmg / 100.0
	var size = 1.0 + st.area / 100.0 + (0.4 if "demon" in hearts else 0.0)
	var radius = s.get("radius", 1.0) * size
	var dur = s.get("dur", 0.0) * (1.0 + st.dur / 100.0)
	var reach = p.pos + aim * min(p.pos.distance_to(target), 9.0)
	# a spirit's repeat must not move you or stack buffs
	var kind = s.kind
	if echo and kind in ["leap", "dash", "blink"]:
		zones.append(_blast(p.pos, radius * 1.2, 0.0, mult, el))
		kind = "none"
	elif echo and kind == "buff":
		p.life = min(st.life, p.life + st.life * 0.1)
		kind = "none"
	match kind:
		"arc":
			_leech(p, s, _arc(p, aim, radius, s.arc, mult, el, h, s.get("execute", 1.0)))
			if st.aftershock > 0:
				zones.append(_blast(p.pos + aim * radius * 0.6, radius * 0.7, 0.35, mult * 0.5, el, p.id, h))
		"proj":
			var n = s.count + int(st.proj_add)
			var full = s.get("spread", 0.0) > 6.0
			for i in n:
				var off = 0.0
				if full: off = TAU * i / n
				elif n > 1:
					var spread = s.get("spread", 0.25 * (n - 1))
					off = lerp(-spread / 2.0, spread / 2.0, float(i) / (n - 1))
				_fire(p.id, p.pos, aim.rotated(off), s.speed, mult, el, s, h, int(st.pierce), size)
		"line":
			var rays = s.get("rays", 1)
			for r in rays:
				var way = aim.rotated((r - (rays - 1) / 2.0) * 0.45)
				for i in s.count:
					var burst = _blast(p.pos + way * (1.2 + i * 1.1), radius, 0.07 * i, mult, el)
					if s.has("freeze"): burst.hold = s.freeze
					zones.append(burst)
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
					if near.distance_to(e.pos) < radius + e.r:
						damage_enemy(p, e, mult, el, h)
						if s.has("knock") and not (e.boss or e.beast) and e.hp > 0:
							var out = e.pos - near
							e.pos = slide(e.pos, (out.normalized() if out.length() > 0.05 else aim.orthogonal()) * s.knock, e.r)
				if s.has("trail"):
					var steps = int(p.pos.distance_to(dest) / 0.9)
					for i in steps + 1:
						zones.append({"pos": p.pos.lerp(dest, float(i) / max(1, steps)), "radius": 0.7 * size, "delay": 0.0, "dur": 2.5 * (1.0 + st.dur / 100.0), "tick": 0.4, "next": 0.2, "mult": s.trail, "el": el, "hostile": false, "heal": 0.0})
				add_fx({"kind": "beam", "a": p.pos, "b": dest, "color": D.ELEMENT_COLORS[el], "t": 0.25, "max": 0.25})
			else:
				zones.append(_blast(dest, radius, 0.0, mult, el))
				if st.aftershock > 0: zones.append(_blast(dest, radius * 1.3, 0.4, mult * 0.5, el))
				shake = 0.2
			p.pos = dest
			p.seq += 1
		"buff":
			var power = 1.0 + st.buff_power / 100.0
			var buff = {}
			for k in s.buff: buff[k] = s.buff[k] * power
			p.buffs.append({"stats": buff, "t": s.dur * (1.0 + (st.buff_dur + st.dur) / 100.0), "name": s.name, "color": D.ELEMENT_COLORS[el]})
			add_fx({"kind": "ring", "pos": p.pos, "radius": 2.0, "color": D.ELEMENT_COLORS[el], "t": 0.4, "max": 0.4})
			if s.has("heal"): p.life = min(st.life, p.life + st.life * s.heal)
		"follow":
			zones.append({"pos": p.pos, "radius": radius, "delay": 0.0, "dur": dur, "tick": s.tick, "next": 0.0, "mult": mult, "el": el, "hostile": false, "heal": 0.0, "follow": p.id})
		"vortex":
			zones.append({"pos": reach, "radius": radius, "delay": 0.0, "dur": dur, "tick": s.tick, "next": 0.0, "mult": mult, "el": el, "hostile": false, "heal": 0.0, "pull": s.pull})
		"wall":
			var side = aim.orthogonal()
			for i in s.count:
				var at = reach + side * (i - (s.count - 1) / 2.0) * 0.9 * size
				if not solid(at):
					zones.append({"pos": at, "radius": radius, "delay": 0.0, "dur": dur, "tick": s.tick, "next": 0.0, "mult": mult, "el": el, "hostile": false, "heal": 0.0, "freeze": s.get("freeze", 0.0)})
		"orbit":
			for i in s.count:
				var turn = TAU * i / s.count
				zones.append({"pos": p.pos + Vector2.from_angle(turn) * s.dist, "radius": radius, "delay": 0.0, "dur": dur, "tick": s.tick, "next": 0.0, "mult": mult, "el": el, "hostile": false, "heal": 0.0, "follow": p.id, "orbit": turn, "dist": s.dist * size})
		"banner":
			var power = 1.0 + st.buff_power / 100.0
			var bless = {}
			for k in s.bless: bless[k] = s.bless[k] * power
			zones.append({"pos": p.pos, "radius": radius, "delay": 0.0, "dur": dur, "tick": 1.0, "next": 0.0, "mult": 0.0, "el": el, "hostile": false, "heal": 0.0, "bless": bless})
		"blink":
			var dest = p.pos
			var d = minf(p.pos.distance_to(target), s.range)
			while d > 0.0:
				if _fits(p.pos + aim * d, 0.3):
					dest = p.pos + aim * d
					break
				d -= 0.25
			zones.append(_blast(p.pos, radius, 0.0, mult, el))
			zones.append(_blast(dest, radius, 0.05, mult, el))
			add_fx({"kind": "beam", "a": p.pos, "b": dest, "color": D.ELEMENT_COLORS[el], "t": 0.25, "max": 0.25})
			p.pos = dest
			p.seq += 1
		"mines":
			for i in s.count + int(min(1, st.extra_deploy)):
				var at = reach + Vector2.from_angle(TAU * i / s.count) * 1.8
				zones.append({"pos": at if not solid(at) else reach, "radius": radius, "delay": 0.0, "dur": 12.0, "trap": true, "arm": 0.4, "mult": mult, "el": el, "hostile": false})
		"curse":
			add_fx({"kind": "ring", "pos": reach, "radius": radius, "color": D.ELEMENT_COLORS[el], "t": 0.45, "max": 0.45})
			for e in enemies.duplicate():
				if e.pos.distance_to(reach) < radius + e.r:
					e.shock = max(e.shock, dur)
					damage_enemy(p, e, mult, el, h)
		"volley":
			var prey = []
			if s.get("seek", false): prey = enemies.filter(func(e): return e.pos.distance_to(reach) < s.spread and sees(p.pos, e.pos))
			for i in s.count:
				var at = reach + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * s.spread * size
				if not prey.is_empty(): at = prey[i % prey.size()].pos
				zones.append(_blast(at, radius, 0.25 + 0.14 * i, mult, el))
		"zone":
			var at = p.pos if s.get("self", false) else reach
			zones.append({"pos": at, "radius": radius, "delay": 0.0, "dur": dur, "tick": s.tick, "next": 0.0, "mult": mult, "el": el, "hostile": false, "heal": s.get("heal", 0.0), "chill": s.get("chill", false)})
		"trap":
			for i in 1 + int(min(1, st.extra_deploy)):
				zones.append({"pos": reach + Vector2(i * 1.4, -i * 1.4) if not solid(reach + Vector2(i * 1.4, -i * 1.4)) else reach, "radius": radius, "delay": 0.0, "dur": 12.0, "trap": true, "arm": 0.4, "mult": mult, "el": el, "hostile": false})
		"nova":
			add_fx({"kind": "ring", "pos": p.pos, "radius": radius, "color": D.ELEMENT_COLORS[el], "t": 0.35, "max": 0.35})
			for e in enemies.duplicate():
				if e.pos.distance_to(p.pos) < radius + e.r:
					damage_enemy(p, e, mult, el, h)
					if s.has("freeze"): e.frozen = s.freeze * (0.3 if e.boss or e.beast else 1.0)
					if s.has("knock") and not (e.boss or e.beast): e.pos = slide(e.pos, (e.pos - p.pos).normalized() * s.knock, e.r)
		"chain":
			var from = p.pos
			var hit = []
			for j in s.jumps + int(st.chain_add):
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
				damage_enemy(p, best, mult * pow(0.9, j), el, h)
			_leech(p, s, hit.size())
			if hit.is_empty():
				add_fx({"kind": "beam", "a": p.pos, "b": reach, "color": D.ELEMENT_COLORS[el], "t": 0.18, "max": 0.18})
		"blast":
			var impact = _blast(reach, radius, s.delay, mult, el)
			if s.has("ignite"): impact.ignite = s.ignite
			zones.append(impact)
			if st.aftershock > 0: zones.append(_blast(reach, radius * 1.3, s.delay + 0.4, mult * 0.5, el))
		"totem":
			var spot = reach if sees(p.pos, reach) else p.pos
			for i in 1 + int(min(1, st.extra_deploy)):
				zones.append({"pos": spot + Vector2(i, -i) if not solid(spot + Vector2(i, -i)) else spot, "radius": 0.4, "delay": 0.0, "dur": dur, "totem": true, "rate": s.rate, "next": 0.0, "mult": mult, "el": el, "hostile": false, "seek": s.get("seek", 0.0), "explode": s.get("explode", 0.0) * size})
	# Hearts that act when the skill is used
	if "thorn" in hearts:
		var spot = p.pos if s.kind in ["nova", "buff"] else reach
		for i in 6:
			var at = spot + Vector2.from_angle(TAU * i / 5.0) * (0.0 if i == 5 else 1.5 * size)
			var root = _blast(at, 1.0 * size, 0.25, mult * 0.3 if s.has("mult") else 0.6, "phys")
			root.root = 1.2
			zones.append(root)
	if "night" in hearts:
		for i in 10:
			_fire(p.id, p.pos, Vector2.from_angle(TAU * i / 10.0), 11.0, 0.45, "cold", {"life": 0.6})
	if "ferry" in hearts:
		p.buffs = p.buffs.filter(func(b): return b.name != "Ferry ward")
		p.buffs.append({"stats": {"guard": 0.3}, "t": 1.5, "name": "Ferry ward", "color": Color(0.55, 0.6, 0.8)})
	if "lamp" in hearts and not echo: p.life = min(st.life, p.life + st.life * 0.06)
	if "hawk" in hearts:
		p.buffs = p.buffs.filter(func(b): return b.name != "Hawk's haste")
		p.buffs.append({"stats": {"speed": 0.25, "move": 0.25}, "t": 2.0, "name": "Hawk's haste", "color": Color(0.9, 0.85, 0.45)})
	if "jewel" in hearts and not echo and p.proc.get("jewel", 0.0) <= 0.0:
		p.proc.jewel = 4.0
		zones.append({"pos": p.pos, "radius": 0.4, "delay": 0.0, "dur": 4.0, "totem": true, "rate": 0.5, "next": 0.3, "mult": 0.35, "el": "light", "hostile": false})
	if "ascetic" in hearts and not echo:
		later.append({"t": 0.6, "src": p.id, "slot": slot, "aim": target})
	for i in range(first_zone, zones.size()):
		zones[i].src = p.id
		if not zones[i].has("root"): zones[i].heart = h
	emit_sound("cast_" + el)
	return true

func _blast(p, radius, delay, mult, el, src = 0, heart = ""):
	return {"pos": p, "radius": radius, "delay": delay, "total": delay, "dur": 0.0, "blast": true, "mult": mult, "el": el, "hostile": false, "src": src, "heart": heart}

# life back for each enemy a draining skill touches
func _leech(p, s, hits):
	if s.has("leech") and hits > 0: p.life = min(p.hero.st.life, p.life + p.hero.st.life * minf(0.12, hits * s.leech))

# returns how many were hit
func _arc(p, aim, radius, width, mult, el, h, execute = 1.0):
	var hits = 0
	add_fx({"kind": "arc", "pos": p.pos, "dir": aim, "radius": radius, "width": width, "color": D.ELEMENT_COLORS[el], "t": 0.15, "max": 0.15})
	for e in enemies.duplicate():
		var d = e.pos - p.pos
		if d.length() < radius + e.r and (d.length() < 0.8 or abs(aim.angle_to(d)) < width / 2.0) and sees(p.pos, e.pos):
			damage_enemy(p, e, mult * (execute if e.hp < e.max * 0.35 else 1.0), el, h)
			hits += 1
	return hits

func _fire(src, from, dir, speed, mult, el, s, h = "", pierce = 0, size = 1.0):
	shots.append({"src": src, "pos": from + dir * 0.4, "vel": dir * speed, "mult": mult, "el": el, "hostile": false, "pierce": s.get("pierce", 0) + pierce,
		"explode": s.get("explode", 0.0) * size, "r": s.get("size", 0.25), "life": s.get("life", 1.1), "hit": [], "heart": h, "chill": s.get("chill", false), "freeze": s.get("freeze", 0.0), "turn": s.get("turn", 0.0), "speed": speed, "back": false})

# ---------- damage to monsters, loot ----------
func damage_enemy(p, e, mult, el, h = ""):
	if p == null or e.hp <= 0 or e.state == "burrow": return
	var st = p.hero.st
	var dmg = randf_range(st.min, st.max) * mult
	var inc = st.inc_dmg + p.buff_value("dmg") * 100.0 + (st.inc_phys if el == "phys" else st.inc_elem) + st.get("dmg_" + el, 0)
	dmg *= 1.0 + inc / 100.0
	var more = 1.0 + st.dmg_more / 100.0
	if el in ["fire", "cold", "light"]: more *= 1.0 + st.elem_more / 100.0
	if e.boss or e.rare: more *= 1.0 + st.boss_more / 100.0
	if e.hp >= e.max * 0.99: more *= 1.0 + st.vs_full / 100.0
	if e.chill > 0 or e.frozen > 0: more *= 1.0 + st.vs_chilled / 100.0
	if p.life < st.life * 0.5: more *= 1.0 + st.low_life / 100.0 * clamp((0.5 - p.life / st.life) * 2.5, 0.0, 1.0)
	if p.moving: more *= 1.0 + st.moving / 100.0
	more *= 1.0 + st.far / 100.0 * clamp((p.pos.distance_to(e.pos) - 3.0) / 5.0, 0.0, 1.0)
	if e.shock > 0: more *= 1.2
	if h != "" and "tiger" in h and e.hp > e.max * 0.5: more *= 1.45
	if h != "" and "stone" in h: more *= 1.25
	if h != "" and "hunter" in h and e.hp < e.max * 0.35: more *= 1.8
	dmg *= more
	if e.get("ward", 0.0) > 0.0: dmg *= 0.5
	if e.broken > 0.0: dmg *= BAL.STAGGER_DAMAGE
	var crit = randf() * 100.0 < st.crit
	if crit: dmg *= 1.8 + st.crit_multi / 100.0
	e.hp -= dmg
	_stagger(e, dmg / (e.max * BAL.STAGGER_NEED) * (BAL.STAGGER_PHYS if el == "phys" else 1.0))
	e.flash = 0.08
	e.src = p.id
	if e.state == "idle": e.state = "chase"
	say_at(e.pos + Vector2(randf_range(-0.2, 0.2), randf_range(-0.2, 0.2)), str(int(ceil(dmg))), Color(1, 0.8, 0.2) if crit else D.ELEMENT_COLORS[el], crit)
	# ailments
	var dot = 1.0 + st.dot / 100.0
	if randf() * 100.0 < st.ignite:
		e.burn = max(e.burn, dmg * 0.25 * dot); e.burn_t = 3.0
	if randf() * 100.0 < st.poison:
		e.venom += dmg * 0.12 * dot; e.venom_t = 4.0
	if randf() * 100.0 < st.chill: e.chill = 2.0
	if randf() * 100.0 < st.freeze_chance: e.frozen = max(e.frozen, 0.25 if e.boss or e.beast else 1.0)
	if randf() * 100.0 < st.shock: e.shock = 3.0
	var heal = dmg * st.leech / 100.0
	if h != "":
		var hearts = h.split(",")
		if "hungry" in hearts:
			heal += dmg * 0.04
			if not (e.boss or e.beast): e.pos = slide(e.pos, (p.pos - e.pos).normalized() * min(1.2, max(0.0, e.pos.distance_to(p.pos) - 1.2)), e.r)
		if "weeping" in hearts and p.proc.get("weeping", 0.0) <= 0.0:
			p.proc.weeping = 0.8
			zones.append({"pos": e.pos, "radius": 1.6 * (1.0 + st.area / 100.0), "delay": 0.0, "dur": 3.0, "tick": 0.4, "next": 0.2, "mult": 0.25, "el": "chaos", "hostile": false, "heal": 0.0, "src": p.id, "heart": ""})
		if "stone" in hearts and not (e.boss or e.beast):
			e.pos = slide(e.pos, (e.pos - p.pos).normalized() * 0.5, e.r)
		if "storm" in hearts and p.proc.get("storm", 0.0) <= 0.0:
			p.proc.storm = 1.0
			add_fx({"kind": "beam", "a": e.pos + Vector2(-3, -3), "b": e.pos, "color": D.ELEMENT_COLORS.light, "t": 0.2, "max": 0.2})
			zones.append({"pos": e.pos, "radius": 1.3, "delay": 0.1, "total": 0.1, "dur": 0.0, "blast": true, "flat": dmg * 1.5, "el": "light", "hostile": false, "src": p.id})
		if "chain" in hearts and p.proc.get("chain", 0.0) <= 0.0:
			p.proc.chain = 2.0
			e.frozen = max(e.frozen, 0.3 if e.boss or e.beast else 1.2)
		if "ash" in hearts:
			e.burn = max(e.burn, dmg * 0.35 * dot); e.burn_t = 3.0
		if "pyre" in hearts and e.hp <= 0 and e in enemies:
			_burst_zone(e.pos, 2.0, e.max * 0.15, "fire", p.id)
		if "serpent" in hearts:
			e.venom += dmg * 0.2 * dot; e.venom_t = 4.0
		if "coil" in hearts:
			e.shock = 3.0
			if randf() < 0.2: e.frozen = max(e.frozen, 0.25 if e.boss or e.beast else 1.0)
		if "debt" in hearts and p.proc.get("debt", 0.0) <= 0.0:
			p.proc.debt = 0.3
			zones.append({"pos": e.pos, "radius": 1.2, "delay": 1.0, "total": 1.0, "dur": 0.0, "blast": true, "flat": dmg * 0.6, "el": "chaos", "hostile": false, "src": p.id})
		if "hoard" in hearts and e.hp <= 0 and e in enemies:
			p.life = min(st.life, p.life + st.life * 0.06)
			p.mana = min(st.mana, p.mana + st.mana * 0.06)
		if "headless" in hearts and p.proc.get("headless", 0.0) <= 0.0:
			p.proc.headless = 0.25
			var others = enemies.filter(func(o): return o != e and o.hp > 0 and o.pos.distance_to(e.pos) < 5.0)
			for o in others.slice(0, 2):
				add_fx({"kind": "beam", "a": e.pos, "b": o.pos, "color": D.ELEMENT_COLORS.light, "t": 0.18, "max": 0.18})
				proc_damage(p, o, dmg * 0.45, "light")
	if heal > 0:
		p.life = min(st.life, p.life + min(heal, st.life * 0.06))
	emit_sound("hit")
	if e.hp > 0 and not (e.boss or e.beast) and e.hp < e.max * st.cull / 100.0: e.hp = 0
	if e.hp <= 0 and e in enemies: _kill(e)

# flat damage from effects: no crits, ailments or Hearts, so nothing loops
func proc_damage(p, e, amount, el):
	if e.hp <= 0: return
	if e.broken > 0.0: amount *= BAL.STAGGER_DAMAGE
	e.hp -= amount
	_stagger(e, amount / (e.max * BAL.STAGGER_NEED))
	e.flash = 0.08
	if p != null: e.src = p.id
	if e.state == "idle": e.state = "chase"
	say_at(e.pos + Vector2(randf_range(-0.3, 0.3), 0), str(int(ceil(amount))), D.ELEMENT_COLORS[el])
	if e.hp <= 0 and e in enemies: _kill(e)

func _burst_zone(at, radius, amount, el, src):
	zones.append({"pos": at, "radius": radius, "delay": 0.05, "total": 0.05, "dur": 0.0, "blast": true, "flat": amount, "el": el, "hostile": false, "src": src})

func _on_death(e):
	var p = players.get(e.src)
	if p == null or p.down: return
	var st = p.hero.st
	if st.explode > 0: _burst_zone(e.pos, 2.0, e.max * st.explode / 100.0, "fire", p.id)
	if st.shatter > 0 and (e.chill > 0 or e.frozen > 0): _burst_zone(e.pos, 2.2, e.max * st.shatter / 100.0, "cold", p.id)
	if st.spread > 0 and e.venom > 0:
		for o in enemies:
			if o.pos.distance_to(e.pos) < 3.0:
				o.venom = max(o.venom, e.venom); o.venom_t = 4.0; o.src = p.id
	if st.kill_heal > 0: p.life = min(st.life, p.life + st.life * st.kill_heal / 100.0)
	if st.rage > 0:
		p.rage = min(6.0, p.rage + 1.0)
		p.rage_t = 4.0

# Everyone in the party gets experience and their own loot.
func _kill(e):
	if not e.boss and e.get("ai", "") == "splitter" and e.xp > 0 and e in enemies:  # bursts into two small ones
		for i in 2:
			var at = e.pos + Vector2.from_angle(i * PI + randf()) * 0.6
			var child = make_enemy(e.type, at if not solid(at) else e.pos)
			child.ai = "swarm"; child.state = "chase"; child.xp = 0; child.r *= 0.65
			child.hp = e.max * 0.22; child.max = child.hp; child.speed *= 1.4; child.dmg *= 0.6
	enemies.erase(e)
	_on_death(e)
	emit_sound("die_big" if e.boss or e.beast else "die")
	add_fx({"kind": "burst", "pos": e.pos, "color": e.color, "t": 0.4, "max": 0.4, "seed": randi()})
	var lv = area.level
	for p in players.values():
		if e.xp > 0:
			reward.emit(p.id, "xp", int(ceil(e.xp * xp_share(p.hero.level, lv))))
			if e.boss:
				reward.emit(p.id, "part", [e.type, 1])
				for k in C.PARTS: reward.emit(p.id, "part", [k, 2])
			else:
				if e.beast:
					reward.emit(p.id, "part", [C.MONSTER_PART[e.type], 6])
					reward.emit(p.id, "part", ["glow", 2])
				elif e.rare or randf() < BAL.PART_CHANCE:
					reward.emit(p.id, "part", [C.MONSTER_PART[e.type], 2 if e.rare else 1])
		for i in 2:
			p.flasks[i] = min(3.0, p.flasks[i] + (1.0 if e.boss else (0.6 if e.rare else 0.12)) * (0.5 if omen("thirst") else 1.0))
		if e.rare or e.boss: trigger_charm(p, "elite")
		if e.xp <= 0 and not e.boss: continue
		if not e.boss:
			reward.emit(p.id, "quest", ["kill", area_id])
			if e.beast and not e.get("keeper", false): reward.emit(p.id, "quest", ["beast", area_id])
		else:
			var name = Q.from("boss", Q.home_of(e.type))
			if name != "" and randf() < BAL.UNIQUE_BOSS: _drop({"item": Hero.unique_item(name, lv + 1), "owner": p.id}, e.pos)
		if randf() < 0.18 or e.rare or e.boss:
			_drop({"gold": int(randi_range(2, 6) * (1 + lv * 0.5) * (8 if e.boss else 1)), "owner": p.id}, e.pos)
		var count = 0
		if e.boss: count = 4 + int(Hunt.reward_bonus(contract) * 4) if not contract.is_empty() else 4
		elif e.beast: count = 3
		elif e.rare: count = 2
		elif randf() < 0.05: count = 1
		for i in count:
			var rar = -1
			if e.boss and i == 0: rar = 2
			_drop({"item": Hero.roll_item(lv + (1 if e.boss else 0), p.hero.st.rarity + (1.0 if e.rare or e.boss else 0.0), "", rar), "owner": p.id}, e.pos)
	if "Splitting" in e.mods:
		for i in 2:
			var at = e.pos + Vector2.from_angle(randf() * TAU) * 0.8
			var child = make_enemy(e.type, at if not solid(at) else e.pos)
			child.state = "chase"; child.xp = int(child.xp * 0.3)
	if "Stormbound" in e.mods:
		for i in 12:
			_enemy_shot(e.pos, Vector2.from_angle(TAU * i / 12.0), 5.0, e.dmg * 0.8, "light")
	if e.beast:
		message.emit("%s is slain" % e.name, Color(1, 0.75, 0.4))
		later_strikes.clear()
	if "Volatile" in e.mods:
		zones.append({"pos": e.pos, "radius": 2.0, "delay": 1.1, "total": 1.1, "dur": 0.0, "blast": true, "dmg": e.dmg * 1.5, "el": "fire", "hostile": true})
	if e.boss:
		boss = null
		for o in enemies: o.hp = 0
		enemies.clear()
		shots.clear()
		later_strikes.clear()
		zones = zones.filter(func(z): return not z.hostile)
		portal = _portal_spot(e.pos)
		if not contract.is_empty():
			var silver = Hunt.moonsilver(contract, hunt_time <= BAL.MOONSET)
			for p in players.values(): reward.emit(p.id, "part", ["moon", silver])
		boss_killed.emit(area_id)

# the way out opens a few steps from where the boss fell, clear of its loot
func _portal_spot(from: Vector2) -> Vector2:
	for d in [5.0, 4.0, 6.0, 3.5]:
		for i in 16:
			var p = from + Vector2.from_angle(TAU * i / 16.0 - PI / 2.0) * d
			if _fits(p, 0.5) and sees(from, p): return p
	return from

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

# rolling into a hit just as it lands
func _perfect(p):
	if p.proc.get("perfect", 0.0) > 0.0 or p.dodge_t < 0.26 - BAL.PERFECT_WINDOW: return
	p.proc.perfect = 1.0
	p.buffs.append({"stats": {"dmg": BAL.PERFECT_DAMAGE}, "t": BAL.PERFECT_TIME, "name": "Hunter's Focus", "color": Color(0.7, 0.95, 1.0)})
	p.mana = min(p.hero.st.mana, p.mana + p.hero.st.mana * 0.1)
	say_at(p.pos, "PERFECT", Color(0.7, 0.95, 1.0), true)
	add_fx({"kind": "ring", "pos": p.pos, "radius": 1.4, "color": Color(0.7, 0.95, 1.0), "t": 0.3, "max": 0.3})
	for e in enemies:
		if (e.boss or e.beast) and e.state != "idle" and e.pos.distance_to(p.pos) < 10.0:
			_stagger(e, BAL.PERFECT_STAGGER)
	emit_sound("pickup")

func _stagger(e, amount):
	if not (e.boss or e.beast) or e.broken > 0.0 or e.hp <= 0: return
	e.stag += amount / e.tough
	if e.stag >= 1.0:
		e.stag = 0.0
		e.tough *= BAL.STAGGER_GROWTH
		e.broken = BAL.STAGGER_TIME
		e.state = "chase"
		if e.boss: e.spin = 0.0
		say_at(e.pos, "BROKEN!", Color(1.0, 0.85, 0.3), true)
		add_fx({"kind": "ring", "pos": e.pos, "radius": 2.5, "color": Color(1.0, 0.85, 0.3), "t": 0.5, "max": 0.5})
		shake = 0.25
		emit_sound("boss")

func hurt(p, amount, el):
	if p.down: return
	if p.dodge_t > 0.0:
		_perfect(p)
		return
	var st = p.hero.st
	if el != "phys":
		trigger_charm(p, el)
		if p.immune.get(el, 0.0) > 0.0: return
	if randf() * 100.0 < st.evade:
		say_at(p.pos, "Evade", Color(0.8, 0.9, 1.0))
		return
	if randf() * 100.0 < st.block:
		say_at(p.pos, "Block", Color(0.8, 0.8, 0.8))
		return
	if el == "phys":
		var armor = st.armor * (1.0 + p.buff_value("armor"))
		amount *= 1.0 - min(0.75, armor / (armor + 10.0 * amount))
	else:
		amount *= 1.0 - st["res_" + el] / 100.0
	if amount > st.life * 0.15: trigger_charm(p, "bighit")
	amount *= (1.0 - p.buff_value("guard")) * (1.0 - st.less_taken / 100.0)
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
func move_player(p, dt, move, sprint = false):
	p.sprinting = sprint and move.length() > 0.1 and not p.down and p.dodge_t <= 0.0
	p.dodge_cd = max(0.0, p.dodge_cd - dt)
	p.moving = false
	if p.down: return
	if p.dodge_t > 0.0:
		p.dodge_t -= dt
		if p.dodge_t > 0.0: p.pos = slide(p.pos, p.dodge_dir * 11.0 * dt, 0.3)
		p.moving = true
	elif move.length() > 0.1:
		var pace = p.hero.st.move * (1.0 + p.buff_value("move") + p.rage * 0.03) * (BAL.SPRINT_SPEED if p.sprinting else 1.0)
		p.pos = slide(p.pos, move.normalized() * pace * dt, 0.3)
		p.facing = move.normalized()
		p.moving = true
	_bump(p)

# bodies are solid: nobody walks through villagers, monsters or bosses.
# A dodge roll slips past ordinary monsters so you cannot be boxed in.
func _bump(p):
	if is_town:
		for n in npcs: _keep_out(p, n.pos, 0.7)
		_keep_out(p, Hubs.WAYPOINT, 0.75)
		_keep_out(p, Hubs.DRUM, 0.75)
		_keep_out(p, Hubs.STASH, 0.75)
	for e in enemies:
		if e.state == "leap" or (p.dodge_t > 0.0 and not (e.boss or e.beast)): continue
		_keep_out(p, e.pos, body_gap(e))

func body_gap(e):
	return e.r * 0.75 + 0.3

func _keep_out(p, at, gap):
	var away = p.pos - at
	var d = away.length()
	if d >= gap: return
	if d < 0.01: away = Vector2(0, 1)
	p.pos = slide(p.pos, away.normalized() * (gap - d), 0.3)

# and monsters stop against hunters instead of standing inside them
func _make_room(e):
	for p in players.values():
		if p.down: continue
		var away = e.pos - p.pos
		var d = away.length()
		var gap = body_gap(e)
		if d < gap and d > 0.01: e.pos = slide(e.pos, away / d * (gap - d), e.r)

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
	for k in p.proc: p.proc[k] = max(0.0, p.proc[k] - dt)
	if p.rage_t > 0.0:
		p.rage_t -= dt
		for i in p.cds.size(): p.cds[i] = max(0.0, p.cds[i] - dt * p.rage * 0.05)
		if p.rage_t <= 0.0: p.rage = 0.0
	if st.aura > 0 and not is_town:
		p.aura_t -= dt
		if p.aura_t <= 0.0:
			p.aura_t = 0.5
			for e in enemies.duplicate():
				if e.pos.distance_to(p.pos) < 2.6 * (1.0 + st.area / 100.0) + e.r and sees(p.pos, e.pos):
					proc_damage(p, e, (st.min + st.max) * 0.25 * st.aura * (1.0 + st.inc_elem / 100.0), "fire")
	if st.storm > 0 and not is_town:
		p.storm_t -= dt
		if p.storm_t <= 0.0:
			p.storm_t = 1.0
			var near = enemies.filter(func(e): return e.state != "idle" and e.pos.distance_to(p.pos) < 8.0)
			if not near.is_empty():
				var e = near[randi() % near.size()]
				add_fx({"kind": "beam", "a": e.pos + Vector2(-3, -3), "b": e.pos, "color": D.ELEMENT_COLORS.light, "t": 0.2, "max": 0.2})
				proc_damage(p, e, (st.min + st.max) * 0.5 * st.storm * (1.0 + (st.inc_elem + st.dmg_light) / 100.0), "light")
	p.life = min(st.life, p.life + (st.regen + st.life * st.regen_pct / 100.0) * dt)
	p.mana = min(st.mana, p.mana + st.mregen * dt)
	for i in 2:
		if p.flask_heal[i] > 0.0:
			var step = min(dt, p.flask_heal[i])
			p.flask_heal[i] -= step
			if i == 0: p.life = min(st.life, p.life + st.life * 0.5 * (1.0 + st.flask / 100.0) * step / 1.2)
			else: p.mana = min(st.mana, p.mana + st.mana * 0.6 * step / 1.2)
	for lamp in props:
		if lamp.used: continue
		if lamp.kind == "track":
			if lamp.pos.distance_to(p.pos) < 1.6: _find_track(lamp, p)
		elif LAMPS.has(lamp.kind):
			if lamp.pos.distance_to(p.pos) < 1.1: _light(lamp, p)
		elif lamp.kind == "checkpoint" and lamp.pos.distance_to(p.pos) < 2.4:
			lamp.used = true
			last_point = props.find(lamp)
			say_at(lamp.pos, "Checkpoint", Color(0.55, 0.85, 1.0), true)
			emit_sound("level")
	for d in drops.duplicate():
		if d.has("gold") and d.owner == p.id and d.pos.distance_to(p.pos) < 1.3:
			say_at(d.pos, "+%d gold" % d.gold, Color(1, 0.85, 0.3))
			drops.erase(d)
			reward.emit(p.id, "gold", d.gold)
			emit_sound("pickup")

const LAMPS = {"might": ["Lamp of Might", {"dmg": 0.3}], "wind": ["Lamp of Wind", {"move": 0.25}],
	"haste": ["Lamp of Haste", {"speed": 0.2}], "stone": ["Lamp of Stone", {"guard": 0.25}]}

# the whole party shares a lamp's blessing
func _light(lamp, by):
	lamp.used = true
	var l = LAMPS[lamp.kind]
	for p in players.values():
		if not p.down: p.buffs.append({"stats": l[1].duplicate(), "t": 45.0, "name": l[0], "color": Color(1.0, 0.8, 0.4)})
	say_at(by.pos, l[0], Color(1.0, 0.8, 0.4), true)
	emit_sound("level")

func update(dt):
	tick_visuals(dt)
	if not contract.is_empty(): _update_hunt(dt)
	for l in later_strikes: l.t -= dt
	for l in later_strikes.filter(func(x): return x.t <= 0.0):
		var p = players.get(l.peer)
		if p != null and not p.down: _hostile_blast(p.pos, l.radius, l.delay, l.dmg, l.el)
	later_strikes = later_strikes.filter(func(x): return x.t > 0.0)
	for l in later: l.t -= dt
	for l in later.filter(func(x): return x.t <= 0.0):
		if players.has(l.src): cast(players[l.src], l.slot, l.aim, true)
	later = later.filter(func(x): return x.t > 0.0)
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
	e.chill = max(0.0, e.chill - dt)
	e.shock = max(0.0, e.shock - dt)
	e.ward = max(0.0, e.get("ward", 0.0) - dt)
	var dps = 0.0
	if e.burn_t > 0.0:
		e.burn_t -= dt
		dps += e.burn
	else: e.burn = 0.0
	if e.venom_t > 0.0:
		e.venom_t -= dt
		dps += e.venom
	else: e.venom = 0.0
	e.ail = (1 if e.burn > 0 else 0) | (2 if e.venom > 0 else 0) | (4 if e.chill > 0 else 0) | (8 if e.shock > 0 else 0)
	if dps > 0.0:
		e.hp -= dps * dt
		if e.hp <= 0.0:
			_kill(e)
			return
	if e.broken > 0.0:  # staggered: helpless
		e.broken -= dt
		return
	if e.boss or e.beast: e.stag = max(0.0, e.stag - dt * 0.012)
	if e.chill > 0.0: dt *= 0.65  # chilled enemies move and act slower
	if e.state in ["leap", "burrow"]:  # in the air or under ground: comes out where the circle was marked
		e.t -= dt
		if e.t <= 0.0:
			if _fits(e.dest, 0.3): e.pos = e.dest
			e.state = "chase"
		return
	if e.frozen > 0.0:
		e.frozen -= dt
		return
	var tp = nearest_player(e.pos)
	if tp == null: return
	var to = tp.pos - e.pos
	var dist = to.length()
	var dir = to / max(dist, 0.001)
	if e.state == "aim":  # drawing back to loose something: rooted while it does
		e.t -= dt
		if e.t <= 0.0:
			_release(e, tp, dir)
			e.state = "chase"
		return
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
				e.struck = o.dodge_t <= 0.0
				hurt(o, e.dmg * 1.3, e.el)
				if e.struck:
					e.state = "chase"
					_make_room(e)
		if e.t <= 0.0 or before.distance_to(e.pos) < 0.02: e.state = "chase"
		return
	if e.state == "windup":
		e.t -= dt
		if e.t <= 0.0:
			e.state = "charge"; e.t = e.get("dash", 0.55); e.struck = false
		return
	if e.boss:
		_update_boss(e, dt, dist, dir, tp)
		return
	var step = e.speed * dt
	if e.beast:  # Marked Beasts have boss moves of their own
		e.sig -= dt
		if e.sig <= 0.0 and e.state == "chase" and sees(e.pos, tp.pos):
			e.sig = 3.5
			boss_move(e, e.moves[randi() % e.moves.size()], dir, tp.pos)
			return
	if e.state == "melee":  # short wind-up before a hit, so you can step away
		e.t -= dt
		if e.t <= 0.0:
			if dist < e.r + 1.0:
				hurt(tp, e.dmg, e.el)
				if "Vampiric" in e.mods: e.hp = min(e.max, e.hp + e.max * 0.08)
			e.state = "chase"
		return
	match e.ai:
		"melee", "brute":
			if dist < e.r + 0.65:
				if e.cd <= 0.0:
					_windup(e, dir, 0.75 if e.ai == "brute" else 0.55); e.cd = 1.7
			else: _walk(e, dir * step)
		"ranged":
			_keep_range(e, tp, dir, step, 3.0, 6.5)
			if e.cd <= 0.0 and dist < 9.0 and sees(e.pos, tp.pos):
				_aim(e, dir, 0.4); e.cd = randf_range(2.0, 2.8)
		"charger":
			if e.cd <= 0.0 and dist < 6.0 and dist > 2.0:
				e.state = "windup"; e.t = 0.5; e.dir = dir; e.cd = 3.5
			elif dist < e.r + 0.65:
				if e.cd <= 2.0:
					_windup(e, dir, 0.5); e.cd = 3.2
			else: _walk(e, dir * step)
		"leaper":
			if e.cd <= 0.0 and dist > 2.0 and dist < 7.0 and sees(e.pos, tp.pos):
				e.state = "leap"; e.t = 0.75; e.dest = tp.pos; e.cd = 3.2
				_hostile_blast(tp.pos, 1.2, 0.75, e.dmg * 1.3, e.el)
			elif dist < e.r + 0.65:
				if e.cd <= 2.2:
					_windup(e, dir, 0.5); e.cd = 3.0
			else: _walk(e, dir * step)
		"caster", "summoner", "healer":
			if dist > 7.0 or not sees(e.pos, tp.pos): _walk(e, dir * step)
			elif dist < 3.5: _walk(e, -dir * step * 0.7)
			if e.cd <= 0.0 and dist < 10.0 and sees(e.pos, tp.pos): _support(e, tp, dir)
		"volley":
			_keep_range(e, tp, dir, step, 3.0, 5.5)
			if e.cd <= 0.0 and dist < 8.0 and sees(e.pos, tp.pos):
				_aim(e, dir, 0.55); e.cd = randf_range(2.8, 3.4)
		"sniper":
			_keep_range(e, tp, dir, step, 4.0, 9.0)
			if e.cd <= 0.0 and dist < 11.0 and sees(e.pos, tp.pos):
				_aim(e, dir, 0.9); e.cd = randf_range(3.4, 4.2)
		"nova":
			if dist > 4.0: _walk(e, dir * step)
			if e.cd <= 0.0 and dist < 7.0 and sees(e.pos, tp.pos):
				_aim(e, dir, 0.7); e.cd = randf_range(3.6, 4.4)
		"turret":
			if e.cd <= 0.0 and dist < 10.0 and sees(e.pos, tp.pos):
				_aim(e, dir, 0.6); e.cd = randf_range(2.4, 3.0)
		"orbiter":
			if dist > 6.0 or not sees(e.pos, tp.pos): _walk(e, dir * step)
			elif dist < 3.5: _walk(e, -dir * step)
			else: _walk(e, dir.orthogonal() * step * (1.0 if e.id % 2 == 0 else -1.0))
			if e.cd <= 0.0 and dist < 8.0 and sees(e.pos, tp.pos):
				_aim(e, dir, 0.35); e.cd = randf_range(2.0, 2.8)
		"spinner":
			if dist < 2.0 and e.cd <= 0.0:
				_hostile_blast(e.pos, 2.1, 0.7, e.dmg * 1.1, e.el)
				_aim(e, dir, 0.7); e.cd = 3.0
			elif dist > e.r + 0.65: _walk(e, dir * step)
		"slammer":
			if dist < 2.8 and e.cd <= 0.0:
				_hostile_blast(e.pos + dir * 1.5, 1.5, 0.8, e.dmg * 1.4, e.el)
				_aim(e, dir, 0.8); e.cd = 3.2
			elif dist > e.r + 0.9: _walk(e, dir * step)
		"breather":
			if dist < 4.2 and e.cd <= 0.0 and sees(e.pos, tp.pos):
				for i in 3:
					_hostile_blast(e.pos + dir * (1.3 + i * 1.25), 0.75 + i * 0.2, 0.75 + i * 0.07, e.dmg, e.el)
				_aim(e, dir, 0.75); e.cd = 3.6
			elif dist > 3.0: _walk(e, dir * step)
		"hexer":
			_keep_range(e, tp, dir, step, 3.0, 6.0)
			if e.cd <= 0.0 and dist < 9.0 and sees(e.pos, tp.pos):
				zones.append({"pos": tp.pos, "radius": 1.5, "delay": 0.9, "total": 0.9, "dur": 3.5, "tick": 0.5, "next": 0.0, "dmg": e.dmg * 0.35, "el": e.el, "hostile": true})
				_aim(e, dir, 0.6); e.cd = randf_range(4.2, 5.0)
		"blinker":
			if e.cd <= 0.0 and dist > 2.5 and dist < 9.0:
				var behind = tp.pos - tp.facing.normalized() * 1.2
				if not solid(behind) and _fits(behind, e.r):
					add_fx({"kind": "ring", "pos": e.pos, "radius": 0.9, "color": e.color, "t": 0.3, "max": 0.3})
					e.pos = behind
					add_fx({"kind": "ring", "pos": e.pos, "radius": 0.9, "color": e.color, "t": 0.3, "max": 0.3})
					_windup(e, (tp.pos - e.pos).normalized(), 0.6)
				e.cd = 4.0
			elif dist < e.r + 0.65:
				if e.cd <= 2.5:
					_windup(e, dir, 0.5); e.cd = 3.6
			else: _walk(e, dir * step)
		"lunger":
			if e.cd <= 0.0 and dist > 1.4 and dist < 4.5 and sees(e.pos, tp.pos):
				e.state = "windup"; e.t = 0.4; e.dir = dir; e.dash = 0.22; e.cd = 2.6
			elif dist < e.r + 0.65:
				if e.cd <= 1.6:
					_windup(e, dir, 0.45); e.cd = 2.4
			else: _walk(e, dir * step)
		"burrower":
			if e.cd <= 0.0 and dist > 2.0 and dist < 8.0:
				e.state = "burrow"; e.t = 1.1; e.dest = tp.pos; e.cd = 4.5
				_hostile_blast(tp.pos, 1.3, 1.1, e.dmg * 1.3, e.el)
			elif dist < e.r + 0.65:
				if e.cd <= 3.0:
					_windup(e, dir, 0.55); e.cd = 4.0
			else: _walk(e, dir * step)
		"warder", "splitter", "swarm":
			if e.ai == "warder":
				e.sig -= dt
				if e.sig <= 0.0:
					var allies = enemies.filter(func(o): return o != e and not o.boss and o.ai != "warder" and o.state != "idle" and o.pos.distance_to(e.pos) < 4.5)
					if not allies.is_empty():
						for o in allies: o.ward = 3.0
						add_fx({"kind": "ring", "pos": e.pos, "radius": 4.5, "color": e.color, "t": 0.45, "max": 0.45})
						e.sig = 6.0
			if dist < e.r + 0.65:
				if e.cd <= 0.0:
					_windup(e, dir, 0.35 if e.ai == "swarm" else 0.6); e.cd = 1.1 if e.ai == "swarm" else 1.8
			else: _walk(e, dir * step)
		"bomber":
			if dist < 1.2:
				zones.append({"pos": e.pos, "radius": 2.0, "delay": 0.8, "total": 0.8, "dur": 0.0, "blast": true, "dmg": e.dmg, "el": e.el, "hostile": true})
				e.hp = 0
				enemies.erase(e)
			else: _walk(e, dir * step)

func _keep_range(e, tp, dir, step, near, far):
	if e.pos.distance_to(tp.pos) > far or not sees(e.pos, tp.pos): _walk(e, dir * step)
	elif e.pos.distance_to(tp.pos) < near: _walk(e, -dir * step * 0.7)

func _aim(e, dir, time):
	e.state = "aim"
	e.t = time
	e.dir = dir

# what leaves the monster when its wind-up ends
func _release(e, tp, dir):
	match e.ai:
		"ranged", "orbiter": _enemy_shot(e.pos, dir, 6.5, e.dmg, e.el)
		"volley":
			for i in 5: _enemy_shot(e.pos, dir.rotated((i - 2) * 0.22), 6.0, e.dmg * 0.8, e.el)
		"sniper": _enemy_shot(e.pos, e.dir, 15.0, e.dmg * 1.8, e.el, 0.28, 1.4)
		"nova":
			for i in 10: _enemy_shot(e.pos, Vector2.from_angle(TAU * i / 10.0 + e.id), 5.0, e.dmg * 0.8, e.el)
		"turret":
			e.volleys = e.get("volleys", 0) + 1
			if e.volleys % 2 == 0:
				for i in 8: _enemy_shot(e.pos, Vector2.from_angle(TAU * i / 8.0), 4.5, e.dmg * 0.8, e.el)
			else:
				for i in 3: _enemy_shot(e.pos, dir.rotated((i - 1) * 0.18), 6.5, e.dmg, e.el)

# a monster draws back before it strikes: step away from the red arc
func _windup(e, dir, time):
	e.state = "melee"
	e.t = time
	add_fx({"kind": "arc", "pos": e.pos, "dir": dir, "radius": e.r + 1.0, "width": 1.6, "color": Color(1.0, 0.25, 0.2), "t": time, "max": time})

func _support(e, tp, dir):
	if e.ai == "caster":
		_hostile_blast(tp.pos, 1.4, 1.0, e.dmg * 1.4, e.el)
		_aim(e, dir, 0.7)
		e.cd = randf_range(2.6, 3.4)
		return
	if e.ai == "summoner" and enemies.filter(func(o): return o.xp <= 0 and not o.boss).size() < 6:
		for i in 2:
			var at = e.pos + Vector2.from_angle(randf() * TAU) * 1.2
			var child = make_enemy(D.MONSTERS[e.type].get("child", "adder"), at if not solid(at) else e.pos)
			child.state = "chase"; child.xp = 0; child.hp *= 0.5; child.max = child.hp
		add_fx({"kind": "ring", "pos": e.pos, "radius": 1.6, "color": e.color, "t": 0.4, "max": 0.4})
		e.cd = 6.0
		return
	if e.ai == "healer":
		var hurt_ones = enemies.filter(func(o): return o != e and not o.boss and not o.beast and o.hp < o.max and o.pos.distance_to(e.pos) < 5.0)
		if not hurt_ones.is_empty():
			for o in hurt_ones: o.hp = min(o.max, o.hp + o.max * 0.15)
			add_fx({"kind": "ring", "pos": e.pos, "radius": 5.0, "color": Color(0.95, 0.7, 0.85), "t": 0.4, "max": 0.4})
			e.cd = 3.0
			return
	_enemy_shot(e.pos, dir, 6.0, e.dmg, e.el)
	e.cd = randf_range(2.0, 2.8)

func _walk(e, delta):
	var p = slide(e.pos, delta, e.r)
	if p.distance_to(e.pos) < delta.length() * 0.3:  # stuck on a corner: sidestep
		var turn = 1.0 if int(e.cd * 0.35 + e.id) % 2 == 0 else -1.0
		p = slide(e.pos, delta.rotated(1.4 * turn), e.r)
		if p.distance_to(e.pos) < delta.length() * 0.3: p = slide(e.pos, delta.rotated(2.3 * turn), e.r)
	for o in enemies:
		if o != e and not o.boss:
			var d = p - o.pos
			var min_d = (e.r + o.r) * 0.8
			if d.length_squared() < min_d * min_d and d.length_squared() > 0.0001:
				p = slide(p, d.normalized() * 0.02, e.r)
	e.pos = p
	_make_room(e)

func _update_boss(e, dt, dist, dir, tp):
	var b = D.BOSSES[e.type]
	if not e.enraged and e.hp < e.max * 0.5:
		e.enraged = true
		e.speed *= 1.2
		message.emit(e.name + " is enraged!", Color(1, 0.4, 0.3))
		emit_sound("boss")
	if not e.desperate and e.hp < e.max * 0.25:
		e.desperate = true
		e.cd = min(e.cd, 0.6)
		message.emit(e.name + " is desperate!", Color(1, 0.3, 0.5))
		emit_sound("boss")
	if e.spin > 0.0:  # spiral in progress
		var before = e.spin
		e.spin -= dt
		if int(before / 0.09) != int(e.spin / 0.09):
			for k in 3:
				_enemy_shot(e.pos, Vector2.from_angle(e.spin * 2.6 + TAU * k / 3.0), 5.5, e.dmg * 0.6, e.el)
	e.t -= dt
	if e.t > 1.1: pass  # rooted while the blow comes down
	elif dist > e.r + 0.9:
		e.pos = slide(e.pos, dir * e.speed * dt, e.r)
		_make_room(e)
	elif e.t <= 0.0:
		_hostile_blast(e.pos + dir * (e.r * 0.75 + 0.5), 1.25, 0.65, e.dmg * 0.8, "phys")
		add_fx({"kind": "arc", "pos": e.pos, "dir": dir, "radius": e.r + 1.2, "width": 1.8, "color": Color(1.0, 0.25, 0.2), "t": 0.65, "max": 0.65})
		e.t = 1.75
	if e.cd > 0.0 or e.spin > 0.0: return
	var moves = b.moves.duplicate()
	moves.append_array(e.get("extra", []))
	if e.enraged: moves.append_array(b.enrage)
	if e.desperate: moves.append_array([b.final, b.final])
	moves = moves.filter(func(x): return x != e.last)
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
		"rain":  # a storm of small marked circles around every player
			for p in players.values():
				if p.down: continue
				for i in 7:
					var spot = p.pos if i == 0 else p.pos + Vector2.from_angle(randf() * TAU) * randf_range(1.2, 4.5)
					_hostile_blast(spot, 1.1, 0.8 + i * 0.17, e.dmg * 1.1, el)
		"cross":  # eruptions in a plus, then in an x
			for turn in 2:
				for a in 4:
					for i in 7:
						_hostile_blast(e.pos + Vector2.from_angle(TAU * a / 4.0 + turn * TAU / 8.0) * (1.6 + i * 1.25), 0.8, 0.8 + turn * 0.8 + i * 0.05, e.dmg * 1.1, el)
		"sweep":  # two opposite arms turning round the boss
			var start = dir.angle() + 0.9
			var turn = 1.0 if randf() < 0.5 else -1.0
			for k in 8:
				for arm in 2:
					for i in 6:
						_hostile_blast(e.pos + Vector2.from_angle(start + turn * k * 0.36 + PI * arm) * (1.4 + i * 1.3), 0.7, 0.9 + k * 0.24, e.dmg * 1.1, el)
		"orbs":
			for i in (6 if e.enraged else 4):
				_enemy_shot(e.pos, Vector2.from_angle(TAU * i / (6 if e.enraged else 4) + randf()), 3.6, e.dmg * 0.9, el, 0.32, 5.0)
				shots.back().home = true
		"cage":
			for i in 12:
				_hostile_blast(at + Vector2.from_angle(TAU * i / 12.0) * 3.0, 0.95, 0.85, e.dmg * 1.1, el)
			_hostile_blast(at, 2.2, 1.65, e.dmg * 1.6, el)
		"wall":  # advancing line with a gap to step through
			var side = dir.orthogonal()
			var gap = randi_range(3, 11)
			for i in 15:
				if abs(i - gap) <= 1: continue
				_enemy_shot(e.pos + side * (i - 7) * 0.8, dir, 4.2, e.dmg, el, 0.3, 3.5)
		"pull":
			for p in players.values():
				var to = e.pos - p.pos
				if p.down or p.dodge_t > 0.0 or to.length() > 12.0 or to.length() < 2.0: continue
				add_fx({"kind": "beam", "a": e.pos, "b": p.pos, "color": e.color, "t": 0.35, "max": 0.35})
				p.pos = slide(p.pos, to.normalized() * min(3.5, to.length() - 1.5), 0.3)
				p.seq += 1
			_hostile_blast(e.pos, 3.4, 1.0, e.dmg * 1.6, el)
		"strike":  # lightning finds every player, three times over
			for p in players.values():
				if p.down: continue
				for i in 3:
					later_strikes.append({"t": i * 0.55, "peer": p.id, "dmg": e.dmg * 1.2, "el": el, "radius": 1.4, "delay": 0.7})
		"stalk":  # a trail of eruptions that walks after you
			for p in players.values():
				if p.down: continue
				for i in 9:
					later_strikes.append({"t": i * 0.28, "peer": p.id, "dmg": e.dmg, "el": el, "radius": 1.0, "delay": 0.65})
		"quake":  # rings spreading out from the boss
			for ring in 4:
				var n = 8 + ring * 5
				for i in n:
					_hostile_blast(e.pos + Vector2.from_angle(TAU * i / n + ring * 0.35) * (2.2 + ring * 2.0), 0.85, 0.8 + ring * 0.4, e.dmg * 1.2, el)
		"spokes":
			var turn = randf() * TAU
			for wave_i in 2:
				for a in 6:
					for i in 7:
						_hostile_blast(e.pos + Vector2.from_angle(turn + TAU * a / 6.0 + wave_i * TAU / 12.0) * (1.5 + i * 1.25), 0.65, 0.85 + wave_i * 0.75, e.dmg * 1.1, el)
		"doom":  # the whole ground burns; stand in a green circle
			var safe = []
			for p in players.values():
				if p.down: continue
				for i in 20:
					var spot = p.pos + Vector2.from_angle(randf() * TAU) * randf_range(2.5, 4.0)
					if _fits(spot, 0.45):
						safe.append(spot)
						break
			if safe.is_empty(): safe = [at]
			zones.append({"pos": e.pos, "radius": 14.0, "delay": 2.2, "total": 2.2, "dur": 0.0, "blast": true, "doom": true, "safe": safe, "dmg": e.dmg * 2.0, "el": el, "hostile": true})
		"wave":
			zones.append({"pos": e.pos, "radius": 0.5, "delay": 0.7, "total": 0.7, "dur": 2.2, "wave": true, "gap": dir.angle() + randf_range(-1.6, 1.6), "dmg": e.dmg * 1.2, "el": el, "hostile": true, "done": []})

func _update_shots(dt):
	for s in shots.duplicate():
		s.life -= dt
		if s.get("home", false):
			var prey = nearest_player(s.pos)
			if prey != null: s.vel = s.vel.rotated(clamp(s.vel.angle_to(prey.pos - s.pos), -1.5 * dt, 1.5 * dt))
		s.pos += s.vel * dt
		var gone = s.life <= 0.0 or (opaque(s.pos) and not s.get("back", false))
		if s.get("turn", 0.0) > 0.0:  # a thrown weapon on its way out, then home
			if not s.back:
				s.turn -= dt
				if s.turn <= 0.0 or opaque(s.pos):
					s.back = true
					s.hit.clear()
					gone = false
			else:
				var owner_p = players.get(s.src)
				if owner_p == null or s.pos.distance_to(owner_p.pos) < 0.6: gone = true
				else: s.vel = (owner_p.pos - s.pos).normalized() * s.speed
		if s.hostile:
			for p in players.values():
				if not gone and not p.down and s.pos.distance_to(p.pos) < s.r + 0.3:
					if p.dodge_t > 0.0: _perfect(p)
					else:
						hurt(p, s.dmg, s.el)
						gone = true
		elif not gone:
			for e in enemies.duplicate():
				if e.id in s.hit or e.pos.distance_to(s.pos) > e.r + s.r: continue
				s.hit.append(e.id)
				if s.get("chill", false): e.chill = 2.0
				if s.explode <= 0.0: damage_enemy(players.get(s.src), e, s.mult, s.el, s.heart)
				if s.pierce > 0: s.pierce -= 1
				else:
					gone = true
					break
		if gone:
			if not s.hostile and s.explode > 0.0:
				var burst = _blast(s.pos - s.vel * dt, s.explode, 0.0, s.mult, s.el, s.src, s.heart)
				if s.get("freeze", 0.0) > 0.0: burst.hold = s.freeze
				zones.append(burst)
			shots.erase(s)

# a wisp drifts to the nearest enemy, or back to its caster
func _hunt(z, dt):
	var goal = null
	var best = 9.0
	for e in enemies:
		var d = e.pos.distance_to(z.pos)
		if d < best and sees(z.pos, e.pos):
			best = d; goal = e.pos
	if goal == null and players.has(z.src): goal = players[z.src].pos
	if goal != null and z.pos.distance_to(goal) > 1.8:
		z.pos = slide(z.pos, (goal - z.pos).normalized() * z.seek * dt, 0.2)

func _update_zones(dt):
	for z in zones.duplicate():
		if z.delay > 0.0:
			z.delay -= dt
			continue
		var color = D.ELEMENT_COLORS[z.el]
		if z.has("doom"):
			for p in players.values():
				if p.pos.distance_to(z.pos) < z.radius and not z.safe.any(func(q): return p.pos.distance_to(q) < SAFE_RADIUS): hurt(p, z.dmg, z.el)
			add_fx({"kind": "ring", "pos": z.pos, "radius": 8.0, "color": color, "t": 0.5, "max": 0.5})
			shake = 0.3
			zones.erase(z)
			continue
		if z.has("blast"):
			add_fx({"kind": "boom", "pos": z.pos, "radius": z.radius, "color": color, "t": 0.3, "max": 0.3})
			if z.hostile:
				if z.radius >= 1.6: emit_sound("slam")
				_hurt_around(z.pos, z.radius + 0.2, z.dmg, z.el)
			else:
				for e in enemies.duplicate():
					if e.pos.distance_to(z.pos) < z.radius + e.r:
						if z.has("flat"): proc_damage(players.get(z.src), e, z.flat, z.el)
						else:
							if z.has("root"): e.frozen = max(e.frozen, z.root * (0.25 if e.boss or e.beast else 1.0))
							damage_enemy(players.get(z.src), e, z.mult, z.el, z.get("heart", ""))
							if z.has("hold") and not (e.boss or e.beast): e.frozen = max(e.frozen, z.hold)
							var by = players.get(z.src)
							if z.has("ignite") and by != null and e.hp > 0:
								e.burn = max(e.burn, (by.hero.st.min + by.hero.st.max) * 0.5 * z.ignite); e.burn_t = 3.0
			zones.erase(z)
			continue
		z.dur -= dt
		if z.has("follow"):
			var owner_p = players.get(z.follow)
			if owner_p == null or owner_p.down:
				zones.erase(z)
				continue
			z.pos = owner_p.pos
			if z.has("orbit"):
				z.orbit += 4.0 * dt
				z.pos += Vector2.from_angle(z.orbit) * z.dist
		if z.has("bless"):
			for p in players.values():
				if not p.down and p.pos.distance_to(z.pos) < z.radius:
					p.buffs = p.buffs.filter(func(b): return b.name != "War Banner")
					p.buffs.append({"stats": z.bless, "t": 0.4, "name": "War Banner", "color": D.ELEMENT_COLORS.fire})
		if z.has("pull"):
			for e in enemies:
				var to = z.pos - e.pos
				if not (e.boss or e.beast) and to.length() > 0.4 and to.length() < z.radius + e.r:
					e.pos = slide(e.pos, to.normalized() * minf(z.pull * dt, to.length()), e.r)
		if z.has("wave"):
			z.radius += 6.0 * dt
			for p in players.values():
				var d = p.pos - z.pos
				if not p.id in z.done and abs(d.length() - z.radius) < 0.4 and abs(angle_difference(d.angle(), z.gap)) > 0.55:
					hurt(p, z.dmg, z.el)  # a dodge roll slips through (and can be perfect)
					z.done.append(p.id)
		elif z.has("trap"):
			z.arm -= dt
			if z.arm <= 0.0 and enemies.any(func(e): return e.pos.distance_to(z.pos) < 1.4 + e.r):
				zones.append(_blast(z.pos, z.radius, 0.0, z.mult, z.el, z.src, z.get("heart", "")))
				z.dur = 0.0
		elif z.has("totem"):
			if z.get("seek", 0.0) > 0.0: _hunt(z, dt)
			z.next -= dt
			if z.next <= 0.0:
				for e in enemies:
					if e.pos.distance_to(z.pos) < 9.0 and sees(z.pos, e.pos):
						_fire(z.src, z.pos, (e.pos - z.pos).normalized(), 13.0, z.mult, z.el, {"explode": z.get("explode", 0.0)}, z.get("heart", ""))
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
						if z.mult <= 0.0 or e.pos.distance_to(z.pos) >= z.radius + e.r: continue
						if z.get("chill", false): e.chill = 2.0
						if z.get("freeze", 0.0) > 0.0 and not (e.boss or e.beast): e.frozen = max(e.frozen, z.freeze)
						damage_enemy(players.get(z.src), e, z.mult, z.el, z.get("heart", ""))
					if z.heal > 0.0:
						for p in players.values():
							if not p.down and p.pos.distance_to(z.pos) < z.radius:
								p.life = min(p.hero.st.life, p.life + p.hero.st.life * z.heal)
		if z.dur <= 0.0: zones.erase(z)
