extends RefCounted
# Scenery made in code: plants, stones, bones and ground cover, in any colours.

static var cache := {}
static var solid_mat: StandardMaterial3D
static var glow_mats := {}

var st := SurfaceTool.new()
var gl: SurfaceTool
var glow_color := Color.WHITE
var rng := RandomNumberGenerator.new()

# key: "kind:colour:second"
static func mesh(kind: String, c1: String, c2: String, variant: int) -> Mesh:
	var key = "%s:%s:%s:%d" % [kind, c1, c2, variant]
	if not cache.has(key):
		var f = new()
		cache[key] = f._make(kind, Color(c1), Color(c2), variant)
	return cache[key]

static func _solid() -> StandardMaterial3D:
	if solid_mat == null:
		solid_mat = StandardMaterial3D.new()
		solid_mat.vertex_color_use_as_albedo = true
		solid_mat.roughness = 0.85
		solid_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return solid_mat

static func _glow(c: Color) -> StandardMaterial3D:
	var key = c.to_html()
	if not glow_mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 1.8
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		glow_mats[key] = m
	return glow_mats[key]

# ---------- shapes ----------
func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color, glow := false):
	var s = st
	if glow:
		if gl == null:
			gl = SurfaceTool.new()
			gl.begin(Mesh.PRIMITIVE_TRIANGLES)
			gl.set_smooth_group(-1)
			glow_color = col
		s = gl
	for v in [a, b, c]:
		s.set_color(col)
		s.add_vertex(v)

# a tapering stem through the points
func tube(points: Array, radii: Array, sides: int, col: Color, tip: Color = Color(0, 0, 0, 0), glow := false):
	var rings = []
	for i in points.size():
		var dir: Vector3 = (points[min(i + 1, points.size() - 1)] - points[max(i - 1, 0)]).normalized()
		var side = dir.cross(Vector3.FORWARD if absf(dir.z) < 0.9 else Vector3.RIGHT).normalized()
		var up = dir.cross(side)
		var ring = []
		for k in sides:
			var a = TAU * k / sides
			ring.append(points[i] + (side * cos(a) + up * sin(a)) * radii[i])
		rings.append(ring)
	for i in points.size() - 1:
		var c = col if tip.a == 0.0 else col.lerp(tip, float(i) / max(1, points.size() - 2))
		for k in sides:
			var n = (k + 1) % sides
			var shade = c.darkened(0.12 * (k % 2))
			_tri(rings[i][k], rings[i][n], rings[i + 1][n], shade, glow)
			_tri(rings[i][k], rings[i + 1][n], rings[i + 1][k], shade, glow)
	var last = points.size() - 1
	if radii[last] > 0.01:
		for k in sides: _tri(points[last], rings[last][k], rings[last][(k + 1) % sides], col.lightened(0.1), glow)

func blob(at: Vector3, r: float, col: Color, squash := 1.0, glow := false):
	var sides = 7
	var rows = 5
	var pts = []
	for j in rows + 1:
		var v = PI * j / rows - PI / 2.0
		var row = []
		for k in sides:
			var a = TAU * k / sides + j * 0.4
			var q = r * (1.0 if j == 0 or j == rows else rng.randf_range(0.78, 1.2))
			row.append(at + Vector3(cos(v) * cos(a), sin(v) * squash, cos(v) * sin(a)) * q)
		pts.append(row)
	for j in rows:
		var c = col.darkened(0.25 * (1.0 - float(j) / rows))
		for k in sides:
			var n = (k + 1) % sides
			_tri(pts[j][k], pts[j][n], pts[j + 1][n], c, glow)
			_tri(pts[j][k], pts[j + 1][n], pts[j + 1][k], c, glow)

func box(at: Vector3, size: Vector3, col: Color, yaw := 0.0, glow := false):
	var b = Basis(Vector3.UP, yaw)
	var h = size / 2.0
	var p = []
	for i in 8:
		p.append(at + b * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
	for f in [[0, 1, 3, 2, 0.15], [4, 5, 7, 6, 0.05], [0, 2, 6, 4, 0.22], [1, 3, 7, 5, 0.1], [2, 3, 7, 6, -0.1]]:
		var c = col.darkened(f[4]) if f[4] >= 0 else col.lightened(-f[4])
		_tri(p[f[0]], p[f[1]], p[f[2]], c, glow)
		_tri(p[f[0]], p[f[2]], p[f[3]], c, glow)

# a thin leaf or blade from `a` to `b`, widest in the middle
func blade(a: Vector3, b: Vector3, width: float, col: Color, glow := false):
	var dir = b - a
	var side = dir.cross(Vector3.UP if absf(dir.normalized().y) < 0.9 else Vector3.RIGHT).normalized() * width
	var mid = a.lerp(b, 0.45)
	_tri(a, mid + side, b, col, glow)
	_tri(a, b, mid - side, col.darkened(0.15), glow)

func _out(a: float, d: float, y := 0.0) -> Vector3:
	return Vector3(cos(a) * d, y, sin(a) * d)

func _r(a: float, b: float) -> float:
	return rng.randf_range(a, b)

# ---------- the things ----------
func _make(kind: String, c1: Color, c2: Color, variant: int) -> Mesh:
	begin(hash(kind) + variant * 977)
	match kind:
		"ice", "crystal", "obsidian":
			var shine = kind == "crystal"
			for i in rng.randi_range(5, 7):
				var a = _r(0, TAU)
				var base = _out(a, 0.0 if i == 0 else _r(0.2, 0.65))
				var h = _r(2.0, 2.8) if i == 0 else _r(0.6, 1.7)
				var lean = _out(a, _r(0.1, 0.55))
				var w = _r(0.14, 0.3)
				tube([base, base + lean * 0.7 + Vector3(0, h * 0.7, 0), base + lean + Vector3(0, h, 0)], [w, w * 0.75, 0.0], 5, c1, c2, shine and i < 3)
				if kind == "obsidian" and i < 3:
					tube([base * 1.15, base * 1.15 + lean * 0.4 + Vector3(0, h * 0.45, 0)], [0.05, 0.0], 4, c2, Color(0, 0, 0, 0), true)
		"basalt":
			for i in 9:
				var at = Vector3.ZERO if i == 0 else _out(i * TAU / 8 + _r(-0.2, 0.2), _r(0.4, 0.75))
				var h = _r(1.6, 2.6) if i == 0 else _r(0.35, 1.7)
				tube([at, at + Vector3(0, h, 0)], [0.27, 0.25], 6, c1, c2)
		"mushroom":
			for i in 3:
				var at = _out(_r(0, TAU), 0.0 if i == 0 else _r(0.6, 0.95))
				var h = _r(2.2, 2.8) if i == 0 else _r(0.7, 1.4)
				var bend = _out(_r(0, TAU), 0.25)
				var top = at + bend + Vector3(0, h, 0)
				tube([at, at + bend * 0.3 + Vector3(0, h * 0.5, 0), top], [h * 0.12, h * 0.09, h * 0.07], 7, c1)
				blob(top + Vector3(0, 0.08, 0), h * 0.35, c2, 0.42)
				for k in 6: blob(top + _out(k * 1.05, h * 0.27, h * 0.2), h * 0.05, c1, 0.6, true)
		"coral":
			for i in 6:
				var a = _r(0, TAU)
				var p0 = _out(a, _r(0.0, 0.3))
				var p1 = p0 + _out(a, _r(0.15, 0.45)) + Vector3(0, _r(0.6, 1.1), 0)
				tube([p0, p1], [0.17, 0.11], 6, c1)
				for k in 2:
					var p2 = p1 + _out(_r(0, TAU), _r(0.2, 0.45)) + Vector3(0, _r(0.25, 0.7), 0)
					tube([p1, p2], [0.1, 0.06], 5, c1, c2)
					blob(p2, 0.09, c2)
		"leafy", "willow", "palm", "deadtree":
			var lean = _out(_r(0, TAU), _r(0.1, 0.4))
			var h = _r(2.1, 2.7) * (1.25 if kind == "palm" else 1.0)
			var mid = lean * 0.3 + Vector3(0, h * 0.5, 0)
			var top = lean + Vector3(0, h, 0)
			tube([Vector3.ZERO, mid, top], [0.3, 0.2, 0.13], 7, c1)
			for i in 4: tube([Vector3(0, 0.25, 0), _out(i * TAU / 4 + 0.5, 0.65)], [0.17, 0.02], 5, c1)
			if kind == "leafy":
				blob(top + Vector3(0, 0.3, 0), 0.68, c2, 0.8)
				for i in 4: blob(top + _out(i * TAU / 4, 0.55, _r(-0.25, 0.25)), _r(0.32, 0.45), c2.lightened(_r(-0.08, 0.15)), 0.75)
			elif kind == "willow":
				blob(top + Vector3(0, 0.2, 0), 0.75, c2, 0.55)
				for i in 34:
					var a = _r(0, TAU)
					var d = _r(0.4, 1.15)
					var from = top + _out(a, d, _r(0.0, 0.35))
					blade(from, from + _out(a, 0.15) + Vector3(0, -_r(0.9, 1.9), 0), 0.07, c2.lightened(_r(-0.1, 0.2)))
			elif kind == "palm":
				for i in 9:
					var a = i * TAU / 9 + _r(-0.2, 0.2)
					var bend = top + _out(a, 0.9, _r(0.15, 0.5))
					blade(top, bend, 0.16, c2)
					blade(bend, bend + _out(a, 0.75, -_r(0.4, 0.8)), 0.14, c2.darkened(0.15))
				for i in 3: blob(top + _out(i * 2.1, 0.17, -0.1), 0.12, c1.lightened(0.15))
			else:
				for i in 5:
					var a = i * TAU / 5 + _r(-0.4, 0.4)
					var from = mid.lerp(top, _r(0.1, 1.0))
					var elbow = from + _out(a, _r(0.4, 0.7), _r(0.2, 0.6))
					tube([from, elbow, elbow + _out(a + _r(-0.8, 0.8), 0.45, _r(0.1, 0.7))], [0.1, 0.06, 0.0], 5, c1)
		"pine":
			var h = _r(2.8, 3.8)
			tube([Vector3.ZERO, Vector3(0, h * 0.4, 0)], [0.2, 0.14], 6, c1.darkened(0.4))
			for i in 4:
				var y = 0.7 + i * h * 0.19
				var w = 1.05 - i * 0.2
				tube([Vector3(0, y, 0), Vector3(0, y + h * 0.24, 0)], [w, 0.02], 9, c1.lightened(i * 0.05))
				tube([Vector3(0, y + h * 0.15, 0), Vector3(0, y + h * 0.255, 0)], [w * 0.42, 0.0], 9, c2)
		"bone":
			for i in 5:
				var x = (i - 2) * 0.34
				var h = 1.9 - absf(i - 2) * 0.35 + _r(-0.15, 0.15)
				for side in [-1.0, 1.0]:
					tube([Vector3(x, 0, side * 0.6), Vector3(x, h * 0.65, side * 0.68), Vector3(x, h, side * 0.25), Vector3(x, h * 0.98, side * 0.05)], [0.11, 0.09, 0.05, 0.0], 5, c1, c2)
			for i in 7: blob(Vector3((i - 3) * 0.27, 0.16, 0), 0.15, c2)
		"monolith":
			var h = _r(1.9, 2.7)
			var yaw = _r(-0.4, 0.4)
			var b = Basis(Vector3.UP, yaw)
			box(Vector3(0, h * 0.5, 0), Vector3(0.72, h, 0.34), c1, yaw)
			box(Vector3(0, h + 0.1, 0), Vector3(0.5, 0.22, 0.3), c1.darkened(0.1), yaw)
			box(Vector3(0, 0.1, 0), Vector3(1.1, 0.2, 0.7), c1.darkened(0.2), yaw)
			for side in [-1.0, 1.0]:
				for i in 4:
					var y = h * (0.28 + i * 0.16)
					box(b * Vector3(_r(-0.08, 0.08), y, side * 0.18), Vector3(_r(0.14, 0.34), 0.05, 0.02), c2, yaw, true)
					box(b * Vector3(_r(-0.12, 0.12), y + 0.08, side * 0.18), Vector3(0.05, _r(0.1, 0.2), 0.02), c2, yaw, true)
		"pillar":
			var h = _r(2.4, 3.1) if variant != 2 else 1.3
			box(Vector3(0, 0.15, 0), Vector3(0.9, 0.3, 0.9), c1.darkened(0.15))
			tube([Vector3(0, 0.3, 0), Vector3(0, h, 0)], [0.3, 0.25], 10, c1)
			tube([Vector3(0, 0.55, 0), Vector3(0, 0.72, 0)], [0.34, 0.34], 10, c2)
			if variant != 2:
				tube([Vector3(0, h - 0.35, 0), Vector3(0, h - 0.18, 0)], [0.32, 0.32], 10, c2)
				box(Vector3(0, h + 0.12, 0), Vector3(0.85, 0.24, 0.85), c1.lightened(0.05))
			else:
				tube([Vector3(0.6, 0.22, 0.3), Vector3(1.4, 0.24, 0.9)], [0.25, 0.23], 10, c1)
		"tomb":
			var yaw = _r(-0.15, 0.15)
			if variant == 0:
				box(Vector3(0, 0.32, 0), Vector3(1.5, 0.64, 0.8), c1, yaw)
				box(Vector3(0, 0.74, 0), Vector3(1.66, 0.2, 0.95), c2, yaw)
			elif variant == 1:
				box(Vector3(0, 0.55, 0), Vector3(0.75, 1.1, 0.22), c1, yaw)
				tube([Vector3(0, 1.1, -0.11), Vector3(0, 1.1, 0.11)], [0.37, 0.37], 10, c1)
				box(Vector3(0, 0.09, 0.45), Vector3(0.8, 0.18, 0.9), c2, yaw)
			else:
				box(Vector3(0, 0.2, 0), Vector3(1.2, 0.4, 1.2), c2, yaw)
				box(Vector3(0, 0.62, 0), Vector3(0.8, 0.44, 0.8), c1, yaw)
				tube([Vector3(0, 0.84, 0), Vector3(0, 1.9, 0)], [0.28, 0.0], 4, c1.lightened(0.1))
		"arch":
			var broken = variant == 2
			for side in [-1.0, 1.0]:
				var h = 1.2 if broken and side > 0 else 2.3
				box(Vector3(side * 0.9, h * 0.5, 0), Vector3(0.4, h, 0.5), c1)
				box(Vector3(side * 0.9, 0.12, 0), Vector3(0.62, 0.24, 0.72), c2)
			if broken: box(Vector3(-0.45, 2.4, 0), Vector3(1.2, 0.3, 0.52), c1.darkened(0.1))
			else:
				for i in 7:
					var a = PI * i / 6.0
					box(Vector3(-cos(a) * 0.9, 2.3 + sin(a) * 0.55, 0), Vector3(0.38, 0.32, 0.52), c1.lightened(0.04 * (i % 2)))
		"stake":
			for i in (3 if variant == 0 else 1):
				var at = _out(i * 2.2, 0.0 if i == 0 else 0.35)
				var h = _r(1.5, 2.3) if i == 0 else _r(0.9, 1.4)
				var tip = at + _out(_r(0, TAU), 0.18, h)
				tube([at, tip], [0.09, 0.05], 5, c1)
				blob(tip + Vector3(0, 0.06, 0), 0.17, c2, 0.9)
				box(tip + Vector3(0, 0.01, 0.15), Vector3(0.05, 0.04, 0.02), Color(0.05, 0.02, 0.02))
				if variant == 1: box(at + Vector3(0, h * 0.7, 0), Vector3(0.9, 0.08, 0.08), c1, _r(0, PI))
		"lantern":
			var h = _r(1.9, 2.4)
			tube([Vector3.ZERO, Vector3(0, h, 0)], [0.1, 0.07], 6, c1)
			box(Vector3(0, 0.1, 0), Vector3(0.45, 0.2, 0.45), c1)
			tube([Vector3(0, h, 0), Vector3(0.45, h + 0.05, 0)], [0.05, 0.04], 5, c1)
			box(Vector3(0.45, h - 0.28, 0), Vector3(0.22, 0.3, 0.22), c2, 0.0, true)
			for y in [h - 0.09, h - 0.46]: box(Vector3(0.45, y, 0), Vector3(0.32, 0.07, 0.32), c1.darkened(0.2))
		"thorn":
			for i in 7:
				var a = _r(0, TAU)
				var p0 = _out(a, _r(0.0, 0.35))
				var p1 = p0 + _out(a, 0.35, _r(0.8, 1.6))
				var p2 = p1 + _out(a + _r(-1.0, 1.0), 0.55, _r(-0.2, 0.5))
				var p3 = p2 + _out(a, 0.4, -_r(0.3, 0.7))
				tube([p0, p1, p2, p3], [0.12, 0.09, 0.06, 0.0], 5, c1)
				for p in [p1, p2]:
					tube([p, p + _out(_r(0, TAU), 0.22, 0.14)], [0.04, 0.0], 4, c2)
					blob(p + Vector3(0, 0.07, 0), 0.07, c2)
		"root":
			for i in 5:
				var a = i * TAU / 5 + _r(-0.3, 0.3)
				var far = _out(a, _r(0.9, 1.3))
				tube([far, far * 0.6 + Vector3(0, _r(0.5, 1.0), 0), _out(a + 0.6, 0.15, _r(1.1, 1.9)), _out(a + 2.0, 0.25, _r(1.7, 2.4))], [0.05, 0.17, 0.13, 0.02], 6, c1, c2)
		"chain":
			var h = _r(1.9, 2.5)
			box(Vector3(0, h * 0.5, 0), Vector3(0.42, h, 0.42), c1, 0.3)
			box(Vector3(0, 0.15, 0), Vector3(0.8, 0.3, 0.8), c1.darkened(0.2), 0.3)
			var from = Vector3(0, h * 0.85, 0)
			for side in [0.0, 2.4]:
				var end = _out(side + variant, 1.3)
				for i in 11:
					var k = i / 10.0
					var p = from.lerp(end, k) - Vector3(0, sin(k * PI) * 0.35, 0)
					box(p, Vector3(0.2, 0.09, 0.09) if i % 2 else Vector3(0.09, 0.2, 0.09), c2, side)
		# ---- ground cover ----
		"grass", "reed":
			var tall = kind == "reed"
			for i in (9 if tall else 11):
				var from = _out(_r(0, TAU), _r(0.0, 0.3))
				var h = _r(0.6, 1.15) if tall else _r(0.18, 0.42)
				var tip = from + _out(_r(0, TAU), _r(0.05, 0.2), h)
				blade(from, tip, 0.028 if tall else 0.035, c1.lightened(_r(-0.12, 0.18)))
				if tall and i % 3 == 0: tube([tip + Vector3(0, -0.16, 0), tip], [0.04, 0.035], 5, c1.darkened(0.55))
		"fern", "tendril":
			for i in 7:
				var a = i * TAU / 7 + _r(-0.3, 0.3)
				var mid = _out(a, _r(0.22, 0.35), _r(0.22, 0.42) if kind == "fern" else _r(0.3, 0.6))
				blade(Vector3.ZERO, mid, 0.09 if kind == "fern" else 0.035, c1)
				blade(mid, mid + _out(a + (0.0 if kind == "fern" else 1.4), 0.25, -_r(0.08, 0.2)), 0.07 if kind == "fern" else 0.025, c1.lightened(0.15))
		"flower":
			for i in 5:
				var from = _out(_r(0, TAU), _r(0.0, 0.35))
				var tip = from + Vector3(0, _r(0.12, 0.3), 0)
				blade(from, tip, 0.015, Color(0.18, 0.3, 0.12))
				for k in 5: blade(tip, tip + _out(k * TAU / 5, 0.09, 0.02), 0.035, c1)
		"leaf":
			for i in 9:
				var from = _out(_r(0, TAU), _r(0.0, 0.5), _r(0.01, 0.05))
				blade(from, from + _out(_r(0, TAU), _r(0.12, 0.22), _r(0.0, 0.03)), 0.06, c1.lightened(_r(-0.2, 0.2)))
		"pebble":
			for i in 5: blob(_out(_r(0, TAU), _r(0.0, 0.45), 0.03), _r(0.05, 0.14), c1.lightened(_r(-0.12, 0.12)), 0.6)
		"mound":
			blob(Vector3.ZERO, _r(0.4, 0.6), c1, 0.28)
			blob(_out(_r(0, TAU), 0.4), _r(0.18, 0.3), c1, 0.3)
		"shard":
			for i in 4:
				var from = _out(_r(0, TAU), _r(0.0, 0.3))
				tube([from, from + _out(_r(0, TAU), 0.08, _r(0.12, 0.34))], [0.05, 0.0], 4, c1, Color(0, 0, 0, 0), i < 2)
		"shroom":
			for i in 5:
				var from = _out(_r(0, TAU), _r(0.0, 0.35))
				var h = _r(0.08, 0.28)
				tube([from, from + Vector3(0, h, 0)], [0.025, 0.02], 5, Color(0.75, 0.7, 0.62))
				blob(from + Vector3(0, h, 0), h * 0.4, c1, 0.5, true)
		"skull":
			for i in 3:
				var at = _out(_r(0, TAU), _r(0.0, 0.4), 0.09)
				blob(at, _r(0.1, 0.14), c1, 0.85)
				var face = _out(_r(0, TAU), 0.11)
				box(at + face + Vector3(0, 0.01, 0), Vector3(0.05, 0.035, 0.05), Color(0.06, 0.03, 0.03))
				tube([at + _out(_r(0, TAU), 0.15, -0.06), at + _out(_r(0, TAU), 0.5, -0.06)], [0.028, 0.028], 4, c1.darkened(0.1))
		"candle":
			for i in 4:
				var from = _out(_r(0, TAU), _r(0.0, 0.28))
				var h = _r(0.1, 0.36)
				tube([from, from + Vector3(0, h, 0)], [0.04, 0.035], 6, c1)
				tube([from + Vector3(0, h, 0), from + Vector3(0, h + 0.1, 0)], [0.025, 0.0], 4, Color(1.0, 0.65, 0.2), Color(0, 0, 0, 0), true)
	return done()

func begin(seed_: int):
	rng.seed = seed_
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)

func done() -> Mesh:
	st.generate_normals()
	st.set_material(_solid())
	var m: ArrayMesh = st.commit()
	if gl != null:
		gl.generate_normals()
		gl.set_material(_glow(glow_color))
		gl.commit(m)
	return m
