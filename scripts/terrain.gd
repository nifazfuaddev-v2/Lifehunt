extends RefCounted
const Biomes = preload("res://scripts/biomes.gd")
# What makes one area look unlike another: water and bridges, chasms, ruins,
# groves, camps and one great landmark. Run by the host while the map is made.
#
# Ground codes: 0 rock wall, 1 open, 2 water or lava, 3 chasm, 4 something stands there.
# Nothing that blocks is ever laid on the ways between regions, so all stay joined.

# water: "", "river", "ponds", "chasm", "lava" (a molten river), "pits" (molten pools)
# then features [kind, how many], the landmark, and the colour of the ground patches
const THEMES = {
	"saltshore": ["ponds", [["wrecks", 5], ["deadwood", 3], ["camp", 1]], "longship", "b8c0a0"],
	"reedmire": ["ponds", [["reeds", 7], ["deadwood", 5]], "hollow_tree", "80b060"],
	"gallows": ["", [["pyres", 5], ["camp", 3], ["deadwood", 3]], "watchtower", "c09070"],
	"cellar": ["chasm", [["stalag", 8], ["crystals", 4], ["bones", 3]], "giant_skull", "7890b0"],
	"barrows": ["", [["graves", 8], ["mesa", 3], ["deadwood", 2]], "colossus", "a0a880"],
	"thornwood": ["", [["ruins", 7], ["grove_dead", 5]], "great_tree", "70a050"],
	"chapel": ["ponds", [["ruins", 4], ["columns", 3], ["graves", 2]], "temple", "a090c8"],
	"keep": ["chasm", [["columns", 5], ["ruins", 3]], "colossus", "b07080"],
	"redroad": ["river", [["grove_pine", 6], ["camp", 2], ["mesa", 2]], "longship", "d8e0f0"],
	"indigo": ["ponds", [["graves", 4], ["grove_pine", 3], ["mesa", 2]], "stone_ring", "b0c0e8"],
	"works": ["", [["camp", 4], ["ruins", 5]], "watchtower", "b09070"],
	"hollow": ["chasm", [["stalag", 7], ["bones", 4], ["camp", 1]], "ribcage", "8090a0"],
	"court": ["pits", [["crystals", 5], ["bones", 5], ["mesa", 2]], "hoard", "d0a860"],
	"shal": ["river", [["grove_pine", 8], ["mesa", 3]], "great_tree", "c0d8d0"],
	"well": ["ponds", [["circle", 3], ["grove_pine", 3], ["deadwood", 2]], "well", "a0a8e0"],
	"haveli": ["chasm", [["columns", 4], ["graves", 5]], "temple", "7090a8"],
	"sinkhole": ["chasm", [["columns", 3], ["bones", 4], ["camp", 1]], "obelisk_court", "e0c080"],
	"roots": ["ponds", [["grove_oak", 4], ["deadwood", 5], ["reeds", 3]], "great_tree", "80a858"],
	"steps": ["chasm", [["columns", 5], ["ruins", 4]], "temple", "d8b070"],
	"grotto": ["ponds", [["crystals", 7], ["stalag", 5]], "crystal_heart", "d8c068"],
	"market": ["", [["camp", 6], ["pyres", 2], ["graves", 2]], "watchtower", "c8a078"],
	"ferry": ["river", [["reeds", 7], ["wrecks", 3]], "longship", "90a070"],
	"sanctum": ["ponds", [["columns", 5], ["ruins", 2]], "obelisk_court", "60c0a0"],
	"throne": ["chasm", [["columns", 5], ["crystals", 4]], "colossus", "9070c0"],
	"cloudfoot": ["ponds", [["grove_oak", 6], ["circle", 2]], "stone_ring", "90c060"],
	"terraces": ["river", [["grove_oak", 5], ["ruins", 3]], "great_tree", "70b058"],
	"monastery": ["", [["ruins", 7], ["graves", 4]], "temple", "90a888"],
	"lamphall": ["", [["columns", 5], ["camp", 2], ["graves", 2]], "colossus", "d0a868"],
	"gorge": ["chasm", [["mesa", 4], ["grove_oak", 3], ["camp", 1]], "watchtower", "8098b8"],
	"peaks": ["chasm", [["mesa", 6], ["stalag", 4]], "giant_skull", "a0c0d0"],
	"shrine": ["ponds", [["circle", 4], ["graves", 4], ["deadwood", 2]], "stone_ring", "b07060"],
	"summit": ["chasm", [["mesa", 4], ["circle", 3]], "ribcage", "8090d0"],
	"ashgate": ["lava", [["ruins", 4], ["camp", 3]], "watchtower", "c07850"],
	"pyres": ["", [["pyres", 8], ["bones", 4], ["camp", 2]], "great_pyre", "c06848"],
	"river": ["lava", [["deadwood", 6], ["bones", 4]], "ribcage", "a09090"],
	"ossuary": ["chasm", [["bones", 8], ["columns", 3]], "giant_skull", "c8b890"],
	"court5": ["pits", [["columns", 5], ["crystals", 4]], "temple", "a870c0"],
	"chains": ["chasm", [["mesa", 4], ["bones", 4], ["pyres", 2]], "colossus", "9090a8"],
	"ghat": ["river", [["wrecks", 6], ["camp", 3]], "longship", "b07860"],
	"last": ["pits", [["ruins", 4], ["circle", 3], ["bones", 3]], "great_pyre", "a05868"],
}

# how much floor each landmark covers
const LANDMARKS = {"longship": 2.6, "hollow_tree": 1.2, "watchtower": 1.8, "giant_skull": 1.7, "colossus": 2.2, "great_tree": 1.4,
	"temple": 2.7, "stone_ring": 3.0, "ribcage": 2.4, "hoard": 2.2, "well": 1.5, "obelisk_court": 2.6, "crystal_heart": 2.0, "great_pyre": 1.6}

static func dress(w, look: String):
	w.decor = []
	w.decks = []
	w.camps = []
	w.landmark = null
	if not THEMES.has(look): return
	var t = THEMES[look]
	match t[0]:
		"river", "lava": _river(w)
		"ponds": _pools(w, 2, 14)
		"pits": _pools(w, 2, 14)
		"chasm": _pools(w, 3, 12)
	_landmark(w, t[2])
	for f in t[1]:
		if f[0] == "grove_oak": continue  # these areas grow their own trees
		for i in f[1] * 3:
			_feature(w, f[0])
	for big in Biomes.of(look).get("big", []):
		for i in big[3]:
			_cluster(w, big)

# a stand of one of the area's own things
static func _cluster(w, big: Array):
	var p = _space(w, 1.8)
	if p == null: return
	var want = randi_range(1, 4)
	var put = []
	for i in 16:
		if put.size() >= want: break
		var q = p if put.is_empty() else p + Vector2.from_angle(randf() * TAU) * randf_range(1.8, 4.5)
		var block: float = big[4]
		if put.any(func(o): return o.distance_to(q) < block * 2.0 + 0.6) or not _clear(w, q, block + 0.2): continue
		put.append(q)
		_add(w, "f:%s:%s:%s:%d" % [big[0], big[1], big[2], randi() % 3], q, randf() * TAU, randf_range(0.8, 1.25), block)

# ---------- where things may go ----------
static func _path_dist(w, p: Vector2) -> float:
	var best = 999.0
	for line in w.paths:
		for i in line.size() - 1:
			var q = Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])
			best = minf(best, p.distance_squared_to(q))
	return sqrt(best)

static func _clear(w, c: Vector2, r: float) -> bool:
	var n = int(ceil(r))
	for y in range(-n, n + 1):
		for x in range(-n, n + 1):
			if x * x + y * y > r * r + 1: continue
			var q = Vector2i(int(c.x) + x, int(c.y) + y)
			if q.x < 1 or q.y < 1 or q.x >= w.W - 1 or q.y >= w.H - 1 or w.grid[q.y * w.W + q.x] != 1: return false
	for i in w.sites.size():
		if c.distance_to(Vector2(w.sites[i])) < r + (11.0 if i == w.sites.size() - 1 else 3.0): return false
	return _path_dist(w, c) > r + 1.6

# a clear patch of the given size near one of the regions, or null
static func _space(w, r: float, tries := 90):
	for i in tries:
		var site = Vector2(w.sites[randi() % w.sites.size()])
		var p = site + Vector2.from_angle(randf() * TAU) * randf_range(r + 3.0, r + 17.0)
		if _clear(w, p, r): return p
	return null

static func _fill(w, c: Vector2, r: float, code: int):
	var n = int(ceil(r))
	for y in range(-n, n + 1):
		for x in range(-n, n + 1):
			var q = Vector2i(int(c.x) + x, int(c.y) + y)
			if Vector2(q.x + 0.5, q.y + 0.5).distance_to(c) <= r and w.grid[q.y * w.W + q.x] == 1:
				w.grid[q.y * w.W + q.x] = code

static func _add(w, model: String, p: Vector2, yaw := 0.0, s := 1.0, block := 0.0):
	w.decor.append([model, p.x, p.y, yaw, s])
	if block > 0.0: _fill(w, p, block, 4)

# ---------- water and drops ----------
static func _river(w):
	var best = {}
	var most = -1
	for attempt in 24:  # keep the course that shows the most water
		var course = _course(w)
		var wet = 0
		for q in course:
			if not _dry(w, q, course[q]): wet += 1
		if wet > most:
			most = wet
			best = course
	for q in best:
		# dry ground inside the river bed is a bridge, unless it is a wide clearing
		if _dry(w, q, best[q]): w.decks.append(q)
		else: w.grid[q.y * w.W + q.x] = 2
	# boards only where water lies close by
	w.decks = w.decks.filter(func(q):
		for d in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			var n = q + d
			if w.grid[n.y * w.W + n.x] == 2: return true
		return false)

# floor cells under one winding line, and whether each lies at a ford
static func _course(w) -> Dictionary:
	var mid = Vector2(w.sites[randi() % w.sites.size()])
	var dir = Vector2.from_angle(randf() * TAU)
	var side = dir.orthogonal()
	mid += side * randf_range(5.0, 8.0) * (1.0 if randf() < 0.5 else -1.0)
	var phase = randf() * 20.0
	var cells = {}
	var t = -float(w.W)
	while t < w.W:
		var c = mid + dir * t + side * sin(t * 0.11 + phase) * 6.0
		var ford = fposmod(t + phase, 23.0) < 3.6  # a bridge every so often
		for y in range(-4, 5):
			for x in range(-4, 5):
				var q = Vector2i(int(c.x) + x, int(c.y) + y)
				if q.x < 2 or q.y < 2 or q.x >= w.W - 2 or q.y >= w.H - 2: continue
				if Vector2(q.x + 0.5, q.y + 0.5).distance_to(c) > 2.9: continue
				if w.grid[q.y * w.W + q.x] != 1: continue
				cells[q] = cells.get(q, false) or ford
		t += 0.6
	return cells

static func _dry(w, q: Vector2i, ford: bool) -> bool:
	var p = Vector2(q) + Vector2(0.5, 0.5)
	if ford or _path_dist(w, p) < 2.0: return true
	for i in w.sites.size():
		if p.distance_to(Vector2(w.sites[i])) < (11.0 if i == w.sites.size() - 1 else 4.0): return true
	return false

static func _pools(w, code: int, count: int):
	for i in count:
		var r = randf_range(2.4, 5.0)
		var p = _space(w, r)
		if p == null:
			r = 2.2
			p = _space(w, r)
		if p == null: continue
		_fill(w, p, r, code)
		for k in 3:
			_fill(w, p + Vector2.from_angle(randf() * TAU) * r * 0.6, r * 0.6, code)
		if code == 2: _add(w, "lilypads", p + Vector2(randf_range(-1, 1), randf_range(-1, 1)), randf() * TAU, randf_range(0.7, 1.0))

# ---------- the landmark ----------
static func _landmark(w, kind: String):
	var r: float = LANDMARKS[kind]
	var p = _space(w, r + 0.6, 500)
	if p == null:
		r *= 0.7
		p = _space(w, r, 300)
	if p == null: return
	w.landmark = p
	var s = r / LANDMARKS[kind]
	var yaw = randf_range(-0.5, 0.5)
	match kind:
		"longship":
			var a = randf_range(0.2, 0.9)
			_add(w, kind, p, a, s)
			var along = Vector2(cos(a), -sin(a))
			for k in [-2.2, -1.1, 0.0, 1.1, 2.2]: _fill(w, p + along * k * s, 1.1 * s, 4)
		"stone_ring":
			_add(w, kind, p, yaw, s)
			_fill(w, p, 0.8, 4)
			for i in 9: _fill(w, p + Vector2.from_angle(i * TAU / 9) * 2.4 * s, 0.55, 4)
		"hoard":
			for i in 6: _add(w, "hoard", p + Vector2.from_angle(i * TAU / 6) * (0.0 if i == 0 else 1.5 * s), randf() * TAU, 1.6 if i == 0 else 1.0, 0.8)
		"well": _add(w, kind, p, yaw, 1.6 * s, r)
		"crystal_heart":
			_add(w, "crystals", p, yaw, 2.8 * s, r)
			for i in 5: _add(w, "crystals", p + Vector2.from_angle(i * TAU / 5) * 2.4, randf() * TAU, 1.1, 0.6)
		"hollow_tree": _add(w, kind, p, randf() * TAU, 1.7 * s, r)
		"great_tree": _add(w, kind, p, randf() * TAU, 1.15 * s, r)
		_: _add(w, kind, p, yaw, s, r)

# ---------- smaller features ----------
static func _feature(w, kind: String):
	match kind:
		"grove_pine": _grove(w, ["pine", "pine_b"], 0.9)
		"grove_oak": _grove(w, ["leaf_tree", "leaf_tree_b", "tree"], 1.0)
		"grove_dead": _grove(w, ["tree", "hollow_tree", "burnttree"], 0.9)
		"deadwood":
			var p = _space(w, 2.6)
			if p == null: return
			_add(w, "hollow_tree" if randf() < 0.5 else "burnttree", p, randf() * TAU, randf_range(0.8, 1.1), 0.7)
			var q = p + Vector2.from_angle(randf() * TAU) * 1.9
			if _clear(w, q, 1.1): _add(w, "deadlog", q, randf() * TAU, randf_range(0.8, 1.1), 0.8)
		"reeds":
			var p = _space(w, 2.0)
			if p == null: return
			for i in 14:
				_add(w, "reeds", p + Vector2(randf_range(-2.4, 2.4), randf_range(-2.4, 2.4)), randf() * TAU, randf_range(0.7, 1.3))
		"camp":
			if w.camps.size() >= 5: return
			var p = _space(w, 3.6)
			if p == null or w.camps.any(func(o): return o.distance_to(p) < 14.0): return
			w.camps.append(p)
			_add(w, "campfire", p, randf() * TAU, 1.0, 0.6)
			var first = randf() * TAU
			for i in randi_range(2, 3):
				var a = first + i * TAU / 3
				_add(w, "tent", p + Vector2.from_angle(a) * 2.7, -a + PI * 0.5 + PI * 0.5, 1.0, 1.0)
			_add(w, "crates", p + Vector2.from_angle(first + PI / 3) * 2.6, randf() * TAU, 1.0, 0.6)
		"ruins": _ruin(w)
		"graves":
			var p = _space(w, 3.0)
			if p == null: return
			for y in 3:
				for x in 2:
					var q = p + Vector2((x - 0.5) * 2.6, (y - 1) * 1.8)
					if randf() < 0.85: _add(w, "gravestones" if randf() < 0.75 else "cross", q, randf_range(-0.2, 0.2), randf_range(0.85, 1.05), 0.55)
		"mesa":
			var p = _space(w, 2.8)
			if p != null: _add(w, "cliff" if randf() < 0.5 else "cliff_b", p, randf() * TAU, randf_range(0.85, 1.15), 2.0)
		"crystals":
			var p = _space(w, 1.6)
			if p != null: _add(w, "crystals", p, randf() * TAU, randf_range(0.9, 1.5), 0.8)
		"stalag":
			var p = _space(w, 1.6)
			if p != null: _add(w, "stalagmite", p, randf() * TAU, randf_range(0.8, 1.35), 0.8)
		"bones":
			var p = _space(w, 2.4)
			if p == null: return
			_add(w, "ribcage", p, randf() * TAU, randf_range(0.45, 0.65), 1.1)
			for i in 7:
				_add(w, "bones" if i % 2 else "bones2", p + Vector2(randf_range(-2.6, 2.6), randf_range(-2.6, 2.6)), randf() * TAU, randf_range(0.8, 1.2))
		"circle":
			var p = _space(w, 3.8)
			if p == null: return
			for i in 6:
				var a = i * TAU / 6
				_add(w, "menhir" if i % 2 else "menhir_b", p + Vector2.from_angle(a) * 3.0, -a, randf_range(0.9, 1.15), 0.55)
			_add(w, "candles", p, randf() * TAU, 1.4)
		"columns":
			var p = _space(w, 3.8)
			if p == null: return
			var turn = randf() < 0.5
			for i in 4:
				for side in [-1.0, 1.0]:
					var o = Vector2(i * 2.0 - 3.0, side * 1.9)
					var q = p + (Vector2(o.y, o.x) if turn else o)
					var pick = randf()
					if pick < 0.7: _add(w, ["column", "column_b", "column_c"][randi() % 3], q, randf() * TAU, 0.95, 0.55)
					elif pick < 0.85: _add(w, "fallen_column", q, randf() * TAU, 0.75, 0.6)
			for i in 4: _add(w, "slabs" if i % 2 else "slabs2", p + Vector2(randf_range(-3, 3), randf_range(-3, 3)), randf() * TAU)
		"pyres":
			var p = _space(w, 2.0)
			if p != null: _add(w, "great_pyre", p, randf() * TAU, randf_range(0.5, 0.65), 1.0)
		"wrecks":
			var p = _space(w, 2.0)
			if p == null: return
			_add(w, "shiprib", p, randf() * TAU, randf_range(0.9, 1.4), 1.0)
			_add(w, "crates", p + Vector2(1.7, 0.4), randf() * TAU, 0.8)

static func _grove(w, models: Array, size: float):
	var p = _space(w, 2.0)
	if p == null: return
	var put = []
	for i in 40:
		if put.size() >= 9: break
		var q = p + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 6.0
		if put.any(func(o): return o.distance_to(q) < 2.1) or not _clear(w, q, 1.0): continue
		put.append(q)
		_add(w, models[randi() % models.size()], q, randf() * TAU, size * randf_range(0.8, 1.15), 0.55)

# the broken walls of a house or shrine, with ways in on every side
static func _ruin(w):
	var p = _space(w, 4.6)
	if p == null: return
	var half = Vector2i(randi_range(3, 4), randi_range(2, 3))
	var c = Vector2i(p)
	for y in range(-half.y, half.y + 1):
		for x in range(-half.x, half.x + 1):
			var edge = abs(x) == half.x or abs(y) == half.y
			if not edge or abs(x) <= 1 or abs(y) == 0 or randf() < 0.22: continue
			w.grid[(c.y + y) * w.W + c.x + x] = 0
	if randf() < 0.6: _add(w, "ruin_arch", Vector2(c) + Vector2(0.5, half.y + 0.5), 0.0, 0.9)
	_add(w, "fallen_column", Vector2(c) + Vector2(randf_range(-1.5, 1.5), randf_range(-1.0, 1.0)), randf() * TAU, 0.8, 0.6)
	for i in 5:
		_add(w, "rubble" if i % 2 else "rubble2", Vector2(c) + Vector2(randf_range(-half.x, half.x), randf_range(-half.y, half.y)), randf() * TAU, randf_range(0.5, 0.8))
