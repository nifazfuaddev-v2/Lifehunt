extends RefCounted
# Creatures built in code. Each is a tree of named parts that actor.gd moves:
# legN, wingL/R, segN, armN, tentN, floatN, head, jaw.
# They face +Z and are sized for a monster of radius 0.4.

const Flora = preload("res://scripts/flora.gd")

# how each body carries itself: off the ground, hopping, or rooted
const HOVER = {"jelly": 0.55, "eye": 0.9, "skull": 0.85, "wraith": 0.18, "bat": 1.0, "moth": 0.95, "flame": 0.35, "crystalling": 0.5,
	"swords": 0.75, "lantern": 0.3, "orbs": 0.8, "raven": 0.9}
const HOP = ["slime", "frog", "mimic"]

static var cache := {}

static func make(body: String, c1: String, c2: String) -> Node3D:
	var key = body + c1 + c2
	if not cache.has(key):
		var maker = new()
		maker._build(body, Color(c1), Color(c2))
		cache[key] = maker.list
	var root := Node3D.new()
	var nodes := {"": root}
	for p in cache[key]:
		var n := MeshInstance3D.new()
		n.name = p[0]
		n.mesh = p[3]
		n.position = p[2]
		var parent = nodes[p[1]]
		if p[1] != "": n.position -= parent.get_meta("at")
		n.set_meta("at", p[2])
		parent.add_child(n)
		nodes[p[0]] = n
	return root

var list := []   # [name, parent, pivot, mesh]
var f
var at := Vector3.ZERO   # pivot of the part being drawn; shapes are given in model space

func _part(name: String, parent: String, pivot: Vector3, draw: Callable):
	f = Flora.new()
	f.begin(hash(name) + list.size())
	at = pivot
	draw.call()
	list.append([name, parent, pivot, f.done()])

func t(points: Array, radii: Array, col: Color, sides := 7, glow := false):
	var p = points.map(func(v): return v - at)
	f.tube(p, radii, sides, col, Color(0, 0, 0, 0), glow)

func b(c: Vector3, r: float, col: Color, squash := 1.0, glow := false):
	f.blob(c - at, r, col, squash, glow)

func x(c: Vector3, size: Vector3, col: Color, yaw := 0.0, glow := false):
	f.box(c - at, size, col, yaw, glow)

func l(a: Vector3, c: Vector3, w: float, col: Color, glow := false):
	f.blade(a - at, c - at, w, col, glow)

const V = Vector3.ZERO

func _eyes(y: float, z: float, gap: float, r: float, col: Color):
	for s in [-1.0, 1.0]: b(Vector3(s * gap, y, z), r, col, 1.0, true)

# a jointed leg from the hip, out to the side and down to the ground
func _leg(name: String, hip: Vector3, knee: Vector3, foot: Vector3, w: float, col: Color, parent := "body"):
	_part(name, parent, hip, func():
		t([hip, knee, foot], [w, w * 0.75, w * 0.25], col, 5)
		b(knee, w * 0.9, col.darkened(0.15)))

func _build(kind: String, c1: Color, c2: Color):
	var dark = c1.darkened(0.35)
	var pale = c1.lightened(0.25)
	match kind:
		"spider":
			_part("body", "", Vector3(0, 0.42, 0), func():
				b(Vector3(0, 0.5, -0.34), 0.36, c1, 0.85)
				b(Vector3(0, 0.42, 0.08), 0.22, dark, 0.8)
				for i in 3: b(Vector3(0, 0.78 - i * 0.05, -0.2 - i * 0.17), 0.07, c2, 0.5, true))
			_part("head", "body", Vector3(0, 0.42, 0.24), func():
				b(Vector3(0, 0.42, 0.33), 0.15, dark)
				_eyes(0.5, 0.45, 0.06, 0.035, c2)
				_eyes(0.45, 0.47, 0.11, 0.022, c2)
				for s in [-1.0, 1.0]: t([Vector3(s * 0.07, 0.4, 0.44), Vector3(s * 0.09, 0.26, 0.54), Vector3(s * 0.04, 0.18, 0.55)], [0.05, 0.03, 0.0], pale, 4))
			for i in 8:
				var s = -1.0 if i < 4 else 1.0
				var z = 0.26 - (i % 4) * 0.15
				var spread = (1.5 - (i % 4)) * 0.22
				_leg("leg%d" % i, Vector3(s * 0.16, 0.42, z), Vector3(s * 0.52, 0.72, z + spread), Vector3(s * 0.78, 0.02, z + spread * 1.9), 0.055, c1)
		"scorpion":
			_part("body", "", Vector3(0, 0.28, 0), func():
				for i in 4: b(Vector3(0, 0.28, 0.22 - i * 0.19), 0.24 - i * 0.025, c1 if i % 2 == 0 else dark, 0.65)
				_eyes(0.4, 0.4, 0.07, 0.035, c2))
			for s in [-1.0, 1.0]:
				var n = "armL" if s < 0 else "armR"
				_part(n, "body", Vector3(s * 0.18, 0.28, 0.3), func():
					t([Vector3(s * 0.18, 0.28, 0.3), Vector3(s * 0.46, 0.34, 0.44), Vector3(s * 0.36, 0.28, 0.68)], [0.08, 0.07, 0.07], c1, 5)
					b(Vector3(s * 0.34, 0.28, 0.74), 0.13, pale, 0.7)
					for k in [-1.0, 1.0]: t([Vector3(s * 0.34 + k * 0.07, 0.28, 0.78), Vector3(s * 0.34 + k * 0.03, 0.28, 1.0)], [0.05, 0.0], c2, 4))
			for i in 6:
				var s = -1.0 if i < 3 else 1.0
				var z = 0.1 - (i % 3) * 0.2
				_leg("leg%d" % i, Vector3(s * 0.16, 0.26, z), Vector3(s * 0.46, 0.4, z), Vector3(s * 0.6, 0.02, z - 0.06), 0.045, dark)
			var prev = "body"
			var pts = [Vector3(0, 0.32, -0.46), Vector3(0, 0.55, -0.66), Vector3(0, 0.84, -0.62), Vector3(0, 1.02, -0.38), Vector3(0, 1.04, -0.08)]
			for i in 4:
				_part("tail%d" % i, prev, pts[i], func():
					t([pts[i], pts[i + 1]], [0.11 - i * 0.012, 0.095 - i * 0.012], c1, 6)
					b(pts[i + 1], 0.09 - i * 0.01, dark)
					if i == 3: t([pts[4], Vector3(0, 0.86, 0.12)], [0.07, 0.0], c2, 5, true))
				prev = "tail%d" % i
		"serpent", "centipede", "worm":
			var n = {"serpent": 8, "centipede": 9, "worm": 6}[kind]
			_part("body", "", Vector3(0, 0.2, 0), func(): b(Vector3(0, 0.2, 0.1), 0.06, c1))
			for i in n:
				var z = 0.3 - i * (0.2 if kind != "worm" else 0.22)
				var up = maxf(0.0, 2.0 - i) * (0.26 if kind == "serpent" else 0.3 if kind == "worm" else 0.06)
				var r = (0.19 - i * 0.012) if kind == "serpent" else (0.16 - i * 0.007) if kind == "centipede" else (0.3 - i * 0.028)
				var c = Vector3(0, r + up, z)
				_part("seg%d" % i, "body", c, func():
					b(c, r, c1 if i % 2 == 0 else c1.darkened(0.15), 0.9)
					if kind == "serpent":
						b(c + Vector3(0, -r * 0.5, 0.02), r * 0.7, c2, 0.6)
						l(c + Vector3(0, r * 0.7, 0.05), c + Vector3(0, r * 1.35, -0.1), 0.05, c2.darkened(0.3))
					elif kind == "centipede":
						b(c + Vector3(0, r * 0.55, 0), r * 0.75, dark, 0.5)
						for s in [-1.0, 1.0]: t([c, c + Vector3(s * 0.3, 0.12, 0), c + Vector3(s * 0.42, -r, -0.05)], [0.035, 0.03, 0.0], c2, 4)
					else: t([c + Vector3(0, 0, -0.07), c + Vector3(0, 0, -0.1)], [r * 1.05, r * 1.05], dark, 9))
			var h = Vector3(0, 0.75 if kind == "serpent" else 0.9 if kind == "worm" else 0.3, 0.46)
			_part("head", "body", h + Vector3(0, -0.05, -0.15), func():
				if kind == "worm":
					t([Vector3(0, 0.62, 0.3), h], [0.3, 0.26], c1, 9)
					for i in 9:
						var a = i * TAU / 9
						var o = Vector3(cos(a), sin(a), 0) * 0.22
						t([h + o, h + o * 0.5 + Vector3(0, 0, 0.26)], [0.055, 0.0], c2.lightened(0.4), 4)
					b(h + Vector3(0, 0, -0.02), 0.13, Color(0.15, 0.02, 0.02))
				else:
					b(h, 0.17, c1, 0.75)
					b(h + Vector3(0, -0.02, 0.16), 0.11, c1, 0.6)
					_eyes(h.y + 0.08, h.z + 0.12, 0.1, 0.035, c2)
					for s in [-1.0, 1.0]:
						t([h + Vector3(s * 0.05, -0.07, 0.22), h + Vector3(s * 0.04, -0.2, 0.24)], [0.025, 0.0], Color(0.9, 0.88, 0.8), 4)
						if kind == "centipede": t([h + Vector3(s * 0.08, 0.08, 0.1), h + Vector3(s * 0.28, 0.36, 0.3)], [0.02, 0.0], c2, 4))
		"slime":
			_part("body", "", V, func():
				b(Vector3(0, 0.32, 0), 0.48, c1, 0.75)
				b(Vector3(0.2, 0.18, 0.22), 0.26, c1.darkened(0.15), 0.7)
				b(Vector3(-0.26, 0.15, -0.14), 0.24, c1.darkened(0.1), 0.7)
				for i in 4: b(Vector3(f.rng.randf_range(-0.25, 0.25), 0.55 + f.rng.randf_range(-0.05, 0.12), f.rng.randf_range(-0.2, 0.2)), 0.07, c2, 1.0, true)
				_eyes(0.42, 0.42, 0.13, 0.065, c2))
		"jelly":
			_part("body", "", Vector3(0, 0.6, 0), func():
				b(Vector3(0, 0.72, 0), 0.4, c1, 0.6)
				t([Vector3(0, 0.62, 0), Vector3(0, 0.55, 0)], [0.42, 0.34], c1.lightened(0.2), 12)
				b(Vector3(0, 0.75, 0), 0.17, c2, 0.8, true))
			for i in 7:
				var a = i * TAU / 7
				var top = Vector3(cos(a) * 0.28, 0.55, sin(a) * 0.28)
				_part("tent%d" % i, "body", top, func():
					t([top, top + Vector3(cos(a) * 0.12, -0.25, sin(a) * 0.12), top + Vector3(cos(a) * 0.02, -0.5, sin(a) * 0.02)], [0.04, 0.025, 0.0], c1.lightened(0.15), 5)
					b(top + Vector3(cos(a) * 0.08, -0.34, sin(a) * 0.08), 0.035, c2, 1.0, true))
		"eye":
			_part("body", "", Vector3(0, 0.4, 0), func():
				b(Vector3(0, 0.4, 0), 0.4, c1)
				b(Vector3(0, 0.4, 0.32), 0.18, c2, 1.0, true)
				b(Vector3(0, 0.4, 0.47), 0.08, Color(0.02, 0.0, 0.02))
				for i in 6:
					var a = i * TAU / 6
					t([Vector3(cos(a) * 0.3, 0.4 + sin(a) * 0.3, 0.22), Vector3(cos(a) * 0.1, 0.4 + sin(a) * 0.1, 0.4)], [0.022, 0.008], c1.darkened(0.45), 4))
			for i in 5:
				var a = PI + i * PI / 4.0
				var from = Vector3(cos(a) * 0.25, 0.4 + sin(a) * 0.15, -0.3)
				_part("tail%d" % i, "body", from, func():
					t([from, from + Vector3(cos(a) * 0.15, -0.15, -0.3), from + Vector3(cos(a) * 0.1, -0.4, -0.45)], [0.06, 0.035, 0.0], c1.darkened(0.3), 5))
		"skull":
			_part("body", "", Vector3(0, 0.35, 0), func():
				b(Vector3(0, 0.42, -0.02), 0.34, c1, 0.95)
				x(Vector3(0, 0.22, 0.16), Vector3(0.36, 0.14, 0.24), c1.darkened(0.08))
				for s in [-1.0, 1.0]:
					b(Vector3(s * 0.12, 0.42, 0.28), 0.095, Color(0.03, 0.01, 0.02))
					b(Vector3(s * 0.12, 0.42, 0.33), 0.04, c2, 1.0, true)
					t([Vector3(s * 0.24, 0.62, 0), Vector3(s * 0.46, 0.82, -0.05), Vector3(s * 0.42, 1.04, 0.05)], [0.08, 0.05, 0.0], c1.darkened(0.3), 5))
			_part("jaw", "body", Vector3(0, 0.2, 0.0), func():
				x(Vector3(0, 0.07, 0.17), Vector3(0.32, 0.08, 0.28), c1.darkened(0.12))
				for i in 5: x(Vector3((i - 2) * 0.062, 0.13, 0.29), Vector3(0.035, 0.07, 0.03), c1.lightened(0.2)))
			for i in 5:
				var a = i * TAU / 5
				_part("float%d" % i, "body", Vector3(cos(a) * 0.55, 0.3, sin(a) * 0.55), func():
					b(Vector3(cos(a) * 0.55, 0.3, sin(a) * 0.55), 0.06, c2, 1.0, true)
					l(Vector3(cos(a) * 0.55, 0.3, sin(a) * 0.55), Vector3(cos(a) * 0.55, 0.62, sin(a) * 0.55), 0.04, c2, true))
		"wraith":
			_part("body", "", Vector3(0, 0.7, 0), func():
				t([Vector3(0, 0.1, -0.05), Vector3(0, 0.55, -0.02), Vector3(0, 1.05, 0), Vector3(0, 1.3, 0.02)], [0.05, 0.3, 0.25, 0.12], c1, 9)
				for i in 11:
					var a = i * TAU / 11
					l(Vector3(cos(a) * 0.24, 0.55, sin(a) * 0.24), Vector3(cos(a) * 0.46, f.rng.randf_range(-0.02, 0.2), sin(a) * 0.46), 0.09, c1.darkened(0.2)))
			_part("head", "body", Vector3(0, 1.3, 0.02), func():
				b(Vector3(0, 1.47, -0.02), 0.22, c1.darkened(0.15))
				b(Vector3(0, 1.43, 0.09), 0.14, Color(0.02, 0.01, 0.03))
				_eyes(1.46, 0.22, 0.062, 0.035, c2))
			for s in [-1.0, 1.0]:
				_part("armL" if s < 0 else "armR", "body", Vector3(s * 0.24, 1.12, 0), func():
					t([Vector3(s * 0.24, 1.12, 0), Vector3(s * 0.46, 0.88, 0.15), Vector3(s * 0.42, 0.78, 0.45)], [0.11, 0.08, 0.03], c1, 6)
					for k in 3: t([Vector3(s * 0.42, 0.78, 0.45), Vector3(s * 0.42 + (k - 1) * 0.07, 0.66, 0.62)], [0.02, 0.0], c2, 4, true))
		"golem":
			_part("body", "", Vector3(0, 0.6, 0), func():
				b(Vector3(0, 0.88, 0), 0.4, c1, 0.95)
				b(Vector3(0, 0.55, 0), 0.24, dark)
				b(Vector3(0, 0.9, 0.34), 0.11, c2, 1.0, true)
				for s in [-1.0, 1.0]: b(Vector3(s * 0.42, 1.14, -0.04), 0.22, pale.darkened(0.15), 0.8))
			_part("head", "body", Vector3(0, 1.2, 0.08), func():
				b(Vector3(0, 1.33, 0.12), 0.18, c1.darkened(0.1), 0.8)
				_eyes(1.34, 0.28, 0.07, 0.032, c2))
			for s in [-1.0, 1.0]:
				_part("armL" if s < 0 else "armR", "body", Vector3(s * 0.5, 1.08, 0), func():
					b(Vector3(s * 0.58, 0.82, 0.02), 0.17, c1)
					b(Vector3(s * 0.62, 0.5, 0.1), 0.22, pale.darkened(0.2))
					x(Vector3(s * 0.62, 0.66, 0.08), Vector3(0.06, 0.08, 0.06), c2, 0.0, true))
				_leg("leg%d" % (0 if s < 0 else 1), Vector3(s * 0.2, 0.5, 0), Vector3(s * 0.24, 0.3, 0.04), Vector3(s * 0.26, 0.04, 0.03), 0.16, dark)
		"bat", "raven":
			var bird = kind == "raven"
			_part("body", "", Vector3(0, 0.3, 0), func():
				b(Vector3(0, 0.3, 0), 0.19, c1, 1.1)
				t([Vector3(0, 0.28, -0.12), Vector3(0, 0.22, -0.46 if bird else -0.3)], [0.1, 0.02], dark, 5))
			_part("head", "body", Vector3(0, 0.42, 0.1), func():
				b(Vector3(0, 0.46, 0.15), 0.13, c1)
				_eyes(0.49, 0.27, 0.055, 0.028, c2)
				if bird: t([Vector3(0, 0.45, 0.25), Vector3(0, 0.4, 0.46)], [0.06, 0.0], Color(0.2, 0.18, 0.2), 5)
				else:
					for s in [-1.0, 1.0]: t([Vector3(s * 0.07, 0.54, 0.12), Vector3(s * 0.15, 0.75, 0.1)], [0.06, 0.0], c1, 4))
			for s in [-1.0, 1.0]:
				_part("wingL" if s < 0 else "wingR", "body", Vector3(s * 0.14, 0.36, 0), func():
					var tip = Vector3(s * 0.95, 0.46, -0.08)
					t([Vector3(s * 0.14, 0.36, 0.02), Vector3(s * 0.55, 0.52, 0.05), tip], [0.045, 0.03, 0.0], dark, 5)
					for i in 5:
						var root = Vector3(s * (0.14 + i * 0.17), 0.38 + i * 0.025, 0.0)
						l(root, root + Vector3(s * (0.1 if bird else 0.04), -0.04, -0.46 + i * 0.05), 0.1 if bird else 0.13, c1.lightened(0.05 * (i % 2))))
		"moth":
			_part("body", "", Vector3(0, 0.35, 0), func():
				b(Vector3(0, 0.34, 0.05), 0.15, c1)
				t([Vector3(0, 0.32, -0.05), Vector3(0, 0.26, -0.5)], [0.13, 0.02], dark, 7))
			_part("head", "body", Vector3(0, 0.42, 0.14), func():
				b(Vector3(0, 0.43, 0.22), 0.11, pale)
				_eyes(0.45, 0.31, 0.065, 0.04, c2)
				for s in [-1.0, 1.0]: t([Vector3(s * 0.04, 0.5, 0.25), Vector3(s * 0.24, 0.76, 0.42)], [0.018, 0.005], dark, 4))
			for s in [-1.0, 1.0]:
				_part("wingL" if s < 0 else "wingR", "body", Vector3(s * 0.1, 0.38, 0), func():
					for w in [[0.75, 0.3, 0.26], [0.62, -0.38, 0.2]]:
						var end = Vector3(s * w[0], 0.46, w[1])
						l(Vector3(s * 0.08, 0.38, 0.02), end, w[2], c1.lightened(0.15 if w[1] > 0 else 0.0))
						b(Vector3(s * 0.08, 0.38, 0.02).lerp(end, 0.62) + Vector3(0, 0.02, 0), 0.075, c2, 0.15, true))
		"tentacle":
			_part("body", "", V, func():
				b(Vector3(0, 0.05, 0), 0.5, dark, 0.35)
				for i in 5:
					var a = i * TAU / 5
					t([Vector3(cos(a) * 0.35, 0.08, sin(a) * 0.35), Vector3(cos(a) * 0.62, 0.22, sin(a) * 0.62), Vector3(cos(a) * 0.82, 0.04, sin(a) * 0.82)], [0.1, 0.06, 0.0], c1.darkened(0.2), 5))
			var prev = "body"
			var pts = [Vector3(0, 0.05, 0), Vector3(0, 0.46, -0.12), Vector3(0, 0.86, -0.13), Vector3(0, 1.2, 0.02), Vector3(0, 1.38, 0.28), Vector3(0, 1.3, 0.52)]
			for i in 5:
				_part("seg%d" % i, prev, pts[i], func():
					t([pts[i], pts[i + 1]], [0.23 - i * 0.04, 0.19 - i * 0.04], c1, 8)
					for k in 2: b(pts[i].lerp(pts[i + 1], 0.3 + k * 0.4) + Vector3(0, -0.02, 0.18 - i * 0.03), 0.055 - i * 0.006, c2, 0.8, i > 2))
				prev = "seg%d" % i
		"treant":
			_part("body", "", Vector3(0, 0.5, 0), func():
				t([Vector3(0, 0.38, 0), Vector3(0.04, 0.85, 0), Vector3(-0.02, 1.3, 0.04)], [0.28, 0.23, 0.17], c1, 8)
				for i in 5:
					var a = i * TAU / 5
					var end = Vector3(cos(a) * 0.5, 1.72, sin(a) * 0.4)
					t([Vector3(0, 1.22, 0), end], [0.07, 0.0], dark, 5)
					b(end, 0.17, c2, 0.75)
				_eyes(1.08, 0.23, 0.09, 0.045, c2.lightened(0.4))
				x(Vector3(0, 0.88, 0.23), Vector3(0.2, 0.08, 0.05), Color(0.05, 0.02, 0.01)))
			for s in [-1.0, 1.0]:
				_part("armL" if s < 0 else "armR", "body", Vector3(s * 0.2, 1.15, 0), func():
					t([Vector3(s * 0.2, 1.15, 0), Vector3(s * 0.62, 0.92, 0.1), Vector3(s * 0.68, 0.48, 0.28)], [0.12, 0.09, 0.07], c1, 6)
					for k in 3: t([Vector3(s * 0.68, 0.48, 0.28), Vector3(s * 0.68 + (k - 1) * 0.16, 0.24, 0.45)], [0.045, 0.0], dark, 4))
				_leg("leg%d" % (0 if s < 0 else 1), Vector3(s * 0.15, 0.45, 0), Vector3(s * 0.3, 0.24, 0.06), Vector3(s * 0.36, 0.02, 0.14), 0.13, dark)
		"beetle":
			_part("body", "", Vector3(0, 0.35, 0), func():
				b(Vector3(0, 0.42, -0.12), 0.43, c1, 0.7)
				x(Vector3(0, 0.72, -0.14), Vector3(0.035, 0.03, 0.62), c2, 0.0, true)
				b(Vector3(0, 0.36, 0.3), 0.23, dark, 0.7))
			_part("head", "body", Vector3(0, 0.35, 0.42), func():
				b(Vector3(0, 0.33, 0.54), 0.16, dark, 0.8)
				t([Vector3(0, 0.4, 0.62), Vector3(0, 0.58, 0.82), Vector3(0, 0.82, 0.84)], [0.075, 0.05, 0.0], c2, 5)
				_eyes(0.38, 0.66, 0.1, 0.035, c2))
			for i in 6:
				var s = -1.0 if i < 3 else 1.0
				var z = 0.25 - (i % 3) * 0.24
				_leg("leg%d" % i, Vector3(s * 0.24, 0.3, z), Vector3(s * 0.52, 0.36, z + 0.05), Vector3(s * 0.62, 0.02, z + (0.12 if i % 3 == 0 else -0.08)), 0.055, dark)
		"hydra":
			_part("body", "", Vector3(0, 0.4, 0), func():
				b(Vector3(0, 0.42, -0.1), 0.37, c1, 0.8)
				t([Vector3(0, 0.4, -0.35), Vector3(0.18, 0.18, -0.78), Vector3(-0.08, 0.1, -1.05)], [0.18, 0.09, 0.0], dark, 7))
			for i in 3:
				var s = i - 1.0
				var base = Vector3(s * 0.2, 0.55, 0.15)
				var end = Vector3(s * 0.52, 1.18 + (0.16 if i == 1 else 0.0), 0.46)
				_part("arm%d" % i, "body", base, func():
					t([base, base.lerp(end, 0.5) + Vector3(0, 0.14, -0.22), end], [0.13, 0.085, 0.07], c1, 7)
					b(end + Vector3(0, 0, 0.08), 0.13, c1.darkened(0.12), 0.75)
					t([end + Vector3(0, -0.03, 0.12), end + Vector3(0, -0.06, 0.32)], [0.08, 0.04], c1.darkened(0.12), 6)
					_eyes(end.y + 0.07, end.z + 0.16, 0.001 if s == 99 else 0.075, 0.028, c2)
					l(end + Vector3(0, 0.08, 0), end + Vector3(0, 0.26, -0.12), 0.05, c2.darkened(0.3)))
			for i in 4:
				var s = -1.0 if i < 2 else 1.0
				var z = 0.16 if i % 2 == 0 else -0.34
				_leg("leg%d" % i, Vector3(s * 0.24, 0.36, z), Vector3(s * 0.44, 0.24, z + 0.04), Vector3(s * 0.48, 0.02, z + 0.12), 0.09, dark)
		"flame":
			_part("body", "", Vector3(0, 0.4, 0), func():
				b(Vector3(0, 0.42, 0), 0.25, c1, 1.1, true)
				b(Vector3(0, 0.44, 0), 0.31, c1.darkened(0.55), 0.3)
				_eyes(0.48, 0.23, 0.08, 0.05, c2)
				for i in 5:
					var a = i * TAU / 5
					t([Vector3(cos(a) * 0.12, 0.55, sin(a) * 0.12), Vector3(cos(a) * 0.2, 0.9 + (i % 2) * 0.22, sin(a) * 0.2)], [0.11, 0.0], c2 if i % 2 else c1, 5, true))
			for i in 6:
				var a = i * TAU / 6
				var p = Vector3(cos(a) * 0.48, 0.3 + (i % 3) * 0.12, sin(a) * 0.48)
				_part("float%d" % i, "body", p, func():
					t([p, p + Vector3(0, 0.22, 0)], [0.06, 0.0], c1, 5, true)
					t([p, p + Vector3(0, -0.08, 0)], [0.06, 0.0], c1, 5, true))
		"crystalling":
			_part("body", "", Vector3(0, 0.5, 0), func():
				t([Vector3(0, 0.5, 0), Vector3(0, 1.08, 0)], [0.24, 0.0], c1, 5)
				t([Vector3(0, 0.5, 0), Vector3(0, 0.05, 0)], [0.24, 0.0], c1.darkened(0.2), 5)
				b(Vector3(0, 0.55, 0.2), 0.09, c2, 1.0, true))
			for i in 6:
				var a = i * TAU / 6
				var p = Vector3(cos(a) * 0.46, 0.5 + (0.22 if i % 2 else -0.12), sin(a) * 0.46)
				_part("float%d" % i, "body", p, func():
					t([p, p + Vector3(cos(a) * 0.06, 0.28, sin(a) * 0.06)], [0.08, 0.0], c1.lightened(0.2), 4, i % 2 == 0)
					t([p, p + Vector3(0, -0.14, 0)], [0.08, 0.0], c1, 4))
		"mimic":
			_part("body", "", V, func():
				x(Vector3(0, 0.24, 0), Vector3(0.82, 0.38, 0.56), c1)
				for s in [-0.3, 0.3]: x(Vector3(s, 0.24, 0), Vector3(0.09, 0.4, 0.58), c2)
				x(Vector3(0, 0.43, 0.01), Vector3(0.7, 0.05, 0.46), Color(0.3, 0.02, 0.03))
				for i in 8: t([Vector3((i - 3.5) * 0.095, 0.42, 0.25), Vector3((i - 3.5) * 0.095, 0.6, 0.27)], [0.035, 0.0], Color(0.9, 0.86, 0.75), 4))
			_part("jaw", "body", Vector3(0, 0.45, -0.28), func():
				x(Vector3(0, 0.62, 0), Vector3(0.84, 0.24, 0.58), c1.lightened(0.06))
				for s in [-0.3, 0.3]: x(Vector3(s, 0.62, 0), Vector3(0.09, 0.26, 0.6), c2)
				x(Vector3(0, 0.57, 0.31), Vector3(0.14, 0.18, 0.04), c2.lightened(0.2))
				for i in 7: t([Vector3((i - 3) * 0.1, 0.5, 0.26), Vector3((i - 3) * 0.1, 0.34, 0.27)], [0.035, 0.0], Color(0.9, 0.86, 0.75), 4)
				_eyes(0.68, 0.31, 0.2, 0.055, Color(1.0, 0.3, 0.15)))
		"swords":
			_part("body", "", Vector3(0, 0.4, 0), func():
				b(Vector3(0, 0.45, 0), 0.15, c2, 1.0, true)
				t([Vector3(0, 0.45, 0), Vector3(0, 0.1, 0)], [0.09, 0.0], c2.darkened(0.4), 5, true))
			for i in 5:
				var a = i * TAU / 5
				var p = Vector3(cos(a) * 0.48, 0.45, sin(a) * 0.48)
				_part("float%d" % i, "body", p, func():
					x(p + Vector3(0, 0.08, 0), Vector3(0.075, 0.66, 0.025), c1, -a + PI / 2)
					t([p + Vector3(0, 0.41, 0), p + Vector3(0, 0.58, 0)], [0.04, 0.0], c1, 4)
					x(p + Vector3(0, -0.27, 0), Vector3(0.24, 0.045, 0.05), Color(0.55, 0.4, 0.15), -a + PI / 2)
					t([p + Vector3(0, -0.28, 0), p + Vector3(0, -0.46, 0)], [0.028, 0.028], Color(0.2, 0.12, 0.08), 5))
		"lantern":
			_part("body", "", Vector3(0, 0.7, 0), func():
				t([Vector3(0, 0.08, 0), Vector3(0, 0.7, 0), Vector3(0, 1.02, 0)], [0.04, 0.24, 0.14], c1, 9)
				b(Vector3(0, 1.16, 0), 0.17, c1.darkened(0.2))
				_eyes(1.17, 0.15, 0.06, 0.03, c2)
				t([Vector3(0.12, 0.92, 0), Vector3(0.42, 0.98, 0.18)], [0.06, 0.04], c1, 5))
			_part("float0", "body", Vector3(0.46, 0.78, 0.22), func():
				x(Vector3(0.46, 0.76, 0.22), Vector3(0.2, 0.26, 0.2), c2, 0.0, true)
				for y in [0.91, 0.61]: x(Vector3(0.46, y, 0.22), Vector3(0.28, 0.06, 0.28), c1.darkened(0.4))
				t([Vector3(0.46, 0.94, 0.22), Vector3(0.43, 0.99, 0.19)], [0.015, 0.015], c1.darkened(0.4), 4))
		"boar", "bull", "stag", "lizard":
			var low = kind == "lizard"
			var h = 0.28 if low else 0.72 if kind == "stag" else 0.52
			_part("body", "", Vector3(0, h, 0), func():
				t([Vector3(0, h, -0.42), Vector3(0, h + 0.05, 0), Vector3(0, h + (0.14 if kind == "bull" else 0.04), 0.3)],
					[0.19, 0.25, 0.28 if kind != "stag" else 0.21] if not low else [0.14, 0.2, 0.15], c1, 9)
				b(Vector3(0, h, -0.42), 0.19 if not low else 0.14, c1)
				b(Vector3(0, h + 0.07, 0.3), 0.27 if kind == "bull" or kind == "boar" else 0.19, c1.darkened(0.1))
				if kind == "boar":
					for i in 7: l(Vector3(0, h + 0.22, 0.3 - i * 0.11), Vector3(0, h + 0.46 - i * 0.02, 0.22 - i * 0.11), 0.05, dark)
				if low:
					for i in 6: l(Vector3(0, h + 0.15, 0.22 - i * 0.12), Vector3(0, h + 0.36, 0.16 - i * 0.12), 0.06, c2))
			var hz = 0.62 if not low else 0.52
			var hy = h + (0.5 if kind == "stag" else 0.06 if not low else 0.04)
			_part("head", "body", Vector3(0, h + 0.06, 0.36), func():
				if kind == "stag": t([Vector3(0, h + 0.08, 0.34), Vector3(0, hy, hz - 0.06)], [0.13, 0.09], c1, 7)
				b(Vector3(0, hy, hz), 0.17 if not low else 0.13, c1, 0.9)
				t([Vector3(0, hy - 0.02, hz + 0.08), Vector3(0, hy - 0.1, hz + 0.32)], [0.11, 0.075], c1.lightened(0.08), 7)
				_eyes(hy + 0.07, hz + 0.13, 0.09, 0.03, Color(1.0, 0.35, 0.2) if kind != "stag" else c2)
				for s in [-1.0, 1.0]:
					if kind == "bull": t([Vector3(s * 0.12, hy + 0.1, hz), Vector3(s * 0.42, hy + 0.16, hz + 0.04), Vector3(s * 0.46, hy + 0.34, hz + 0.24)], [0.065, 0.045, 0.0], c2, 5)
					elif kind == "boar": t([Vector3(s * 0.08, hy - 0.12, hz + 0.24), Vector3(s * 0.2, hy - 0.04, hz + 0.38), Vector3(s * 0.2, hy + 0.1, hz + 0.34)], [0.045, 0.03, 0.0], c2, 5)
					elif kind == "stag":
						var root = Vector3(s * 0.07, hy + 0.14, hz - 0.02)
						var mid = root + Vector3(s * 0.26, 0.26, -0.08)
						t([root, mid, mid + Vector3(s * 0.1, 0.28, 0.06)], [0.035, 0.028, 0.0], c2, 4, true)
						t([mid, mid + Vector3(s * 0.2, 0.06, 0.12)], [0.025, 0.0], c2, 4, true)
						t([root.lerp(mid, 0.5), root.lerp(mid, 0.5) + Vector3(0, 0.2, 0.12)], [0.022, 0.0], c2, 4, true))
			for i in 4:
				var s = -1.0 if i < 2 else 1.0
				var z = 0.26 if i % 2 == 0 else -0.36
				var out = 0.38 if low else 0.2
				_leg("leg%d" % i, Vector3(s * 0.16, h - 0.06, z), Vector3(s * out, h * 0.52, z - 0.04), Vector3(s * (out + 0.02), 0.02, z + 0.04), 0.09 if not low else 0.07, dark)
			_part("tail0", "body", Vector3(0, h + 0.04, -0.52), func():
				if low: t([Vector3(0, h, -0.46), Vector3(0, 0.16, -0.86), Vector3(0.1, 0.08, -1.2)], [0.12, 0.07, 0.0], c1, 7)
				else:
					t([Vector3(0, h + 0.06, -0.54), Vector3(0, h - 0.18, -0.68)], [0.03, 0.02], dark, 4)
					b(Vector3(0, h - 0.22, -0.69), 0.06, dark))
		"frog":
			_part("body", "", Vector3(0, 0.25, 0), func():
				b(Vector3(0, 0.34, 0), 0.38, c1, 0.75)
				b(Vector3(0, 0.25, 0.14), 0.28, c1.lightened(0.25), 0.6)
				for s in [-1.0, 1.0]:
					b(Vector3(s * 0.18, 0.6, 0.18), 0.12, c1.darkened(0.1))
					b(Vector3(s * 0.19, 0.63, 0.27), 0.065, c2, 1.0, true)
				for i in 5: b(Vector3(f.rng.randf_range(-0.22, 0.22), 0.6, f.rng.randf_range(-0.26, 0.05)), 0.05, c2.darkened(0.2)))
			_part("jaw", "body", Vector3(0, 0.3, 0.1), func(): x(Vector3(0, 0.25, 0.34), Vector3(0.42, 0.07, 0.2), Color(0.45, 0.08, 0.1)))
			for i in 4:
				var s = -1.0 if i < 2 else 1.0
				var back = i % 2 == 1
				_leg("leg%d" % i, Vector3(s * 0.28, 0.25, -0.18 if back else 0.2), Vector3(s * 0.54, 0.34 if back else 0.16, -0.08 if back else 0.3), Vector3(s * 0.5, 0.02, -0.38 if back else 0.44), 0.085 if back else 0.065, dark)
		"totem":
			_part("body", "", V, func():
				b(Vector3(0, 0.06, 0), 0.4, dark, 0.3)
				t([Vector3(0, 0.05, 0), Vector3(0, 1.0, 0)], [0.23, 0.18], c1, 8)
				for i in 2:
					x(Vector3(0, 0.36 + i * 0.4, 0.2), Vector3(0.26, 0.1, 0.06), c1.lightened(0.15))
					_eyes(0.46 + i * 0.4, 0.22, 0.07, 0.035, c2))
			_part("head", "body", Vector3(0, 1.0, 0), func():
				b(Vector3(0, 1.2, 0), 0.22, c1.lightened(0.08), 0.9)
				_eyes(1.22, 0.19, 0.08, 0.05, c2)
				for s in [-1.0, 1.0]: t([Vector3(s * 0.16, 1.3, 0), Vector3(s * 0.44, 1.46, 0), Vector3(s * 0.4, 1.74, 0.05)], [0.07, 0.045, 0.0], dark, 5))
			for i in 4:
				var a = i * TAU / 4
				var p = Vector3(cos(a) * 0.5, 0.75, sin(a) * 0.5)
				_part("float%d" % i, "body", p, func(): x(p, Vector3(0.1, 0.18, 0.04), c2, -a + PI / 2, true))
		"shroom":
			_part("body", "", Vector3(0, 0.3, 0), func():
				t([Vector3(0, 0.22, 0), Vector3(0, 0.72, 0)], [0.24, 0.17], c1, 9)
				_eyes(0.55, 0.2, 0.08, 0.045, c2.lightened(0.5)))
			_part("head", "body", Vector3(0, 0.72, 0), func():
				b(Vector3(0, 0.9, 0), 0.48, c2, 0.45)
				t([Vector3(0, 0.82, 0), Vector3(0, 0.72, 0)], [0.44, 0.16], c1.darkened(0.15), 12)
				for i in 7: b(Vector3(cos(i * 0.9) * 0.3, 1.04, sin(i * 0.9) * 0.3), 0.065, c1.lightened(0.3), 0.5, true))
			for s in [-1.0, 1.0]:
				_part("armL" if s < 0 else "armR", "body", Vector3(s * 0.2, 0.5, 0), func():
					t([Vector3(s * 0.2, 0.52, 0), Vector3(s * 0.38, 0.36, 0.12)], [0.07, 0.04], c1, 5))
				_leg("leg%d" % (0 if s < 0 else 1), Vector3(s * 0.12, 0.28, 0), Vector3(s * 0.16, 0.16, 0.05), Vector3(s * 0.18, 0.02, 0.06), 0.09, c1.darkened(0.2))
		"imp":
			_part("body", "", Vector3(0, 0.45, 0), func():
				b(Vector3(0, 0.55, 0), 0.22, c1, 1.15)
				b(Vector3(0, 0.5, 0.12), 0.13, c1.lightened(0.15)))
			_part("head", "body", Vector3(0, 0.78, 0.02), func():
				b(Vector3(0, 0.92, 0.05), 0.19, c1)
				_eyes(0.95, 0.22, 0.075, 0.042, c2)
				for s in [-1.0, 1.0]:
					t([Vector3(s * 0.1, 1.06, 0.02), Vector3(s * 0.2, 1.24, -0.04), Vector3(s * 0.13, 1.36, -0.08)], [0.055, 0.035, 0.0], dark, 5)
					t([Vector3(s * 0.17, 0.92, 0), Vector3(s * 0.4, 1.02, -0.08)], [0.055, 0.0], c1, 4))
			for s in [-1.0, 1.0]:
				_part("armL" if s < 0 else "armR", "body", Vector3(s * 0.2, 0.68, 0), func():
					t([Vector3(s * 0.2, 0.68, 0), Vector3(s * 0.38, 0.5, 0.08), Vector3(s * 0.34, 0.4, 0.3)], [0.065, 0.045, 0.035], c1, 5)
					for k in 3: t([Vector3(s * 0.34, 0.4, 0.3), Vector3(s * 0.34 + (k - 1) * 0.05, 0.34, 0.44)], [0.018, 0.0], c2, 4, true))
				_part("wingL" if s < 0 else "wingR", "body", Vector3(s * 0.1, 0.7, -0.16), func():
					var tip = Vector3(s * 0.66, 1.05, -0.28)
					t([Vector3(s * 0.1, 0.7, -0.16), tip], [0.03, 0.0], dark, 4)
					for i in 3: l(Vector3(s * (0.2 + i * 0.18), 0.76 + i * 0.1, -0.19), Vector3(s * (0.18 + i * 0.2), 0.42 + i * 0.13, -0.3), 0.08, c1.darkened(0.2)))
				_leg("leg%d" % (0 if s < 0 else 1), Vector3(s * 0.11, 0.38, 0), Vector3(s * 0.17, 0.22, 0.12), Vector3(s * 0.15, 0.02, 0.0), 0.075, dark)
			_part("tail0", "body", Vector3(0, 0.4, -0.16), func():
				t([Vector3(0, 0.4, -0.16), Vector3(0.05, 0.14, -0.44), Vector3(0, 0.3, -0.66)], [0.04, 0.025, 0.012], c1, 5)
				t([Vector3(0, 0.3, -0.66), Vector3(0, 0.46, -0.72)], [0.055, 0.0], c2, 4, true))
		"mantis":
			_part("body", "", Vector3(0, 0.5, 0), func():
				t([Vector3(0, 0.46, -0.55), Vector3(0, 0.52, -0.08)], [0.06, 0.17], c1, 7)
				t([Vector3(0, 0.52, -0.08), Vector3(0, 1.02, 0.16)], [0.13, 0.08], c1.lightened(0.08), 7))
			_part("head", "body", Vector3(0, 1.02, 0.16), func():
				b(Vector3(0, 1.14, 0.2), 0.12, c1, 0.85)
				_eyes(1.17, 0.27, 0.1, 0.06, c2)
				for s in [-1.0, 1.0]: t([Vector3(s * 0.04, 1.22, 0.22), Vector3(s * 0.2, 1.46, 0.36)], [0.014, 0.004], dark, 4))
			for s in [-1.0, 1.0]:
				_part("armL" if s < 0 else "armR", "body", Vector3(s * 0.1, 0.86, 0.1), func():
					t([Vector3(s * 0.1, 0.86, 0.1), Vector3(s * 0.34, 0.76, 0.3), Vector3(s * 0.28, 1.12, 0.48)], [0.05, 0.045, 0.04], c1, 5)
					l(Vector3(s * 0.28, 1.12, 0.48), Vector3(s * 0.18, 0.56, 0.78), 0.075, c2))
			for i in 4:
				var s = -1.0 if i < 2 else 1.0
				var z = 0.0 if i % 2 == 0 else -0.28
				_leg("leg%d" % i, Vector3(s * 0.12, 0.48, z), Vector3(s * 0.46, 0.62, z - 0.04), Vector3(s * 0.56, 0.02, z + (0.22 if i % 2 == 0 else -0.24)), 0.04, dark)
		"hand":
			_part("body", "", Vector3(0, 0.25, 0), func():
				b(Vector3(0, 0.28, -0.05), 0.26, c1, 0.55)
				t([Vector3(0, 0.28, -0.2), Vector3(0, 0.34, -0.55)], [0.16, 0.13], c1.darkened(0.1), 8)
				b(Vector3(0, 0.34, -0.57), 0.11, c2, 0.9)
				b(Vector3(0, 0.44, -0.02), 0.075, Color(0.9, 0.85, 0.3), 1.0, true))
			var roots = [[-0.18, 0.08, -0.5], [-0.08, 0.16, -0.25], [0.04, 0.18, 0.0], [0.16, 0.14, 0.3], [0.22, -0.06, 1.0]]
			for i in 5:
				var from = Vector3(roots[i][0], 0.3, roots[i][1])
				var d = Vector3(sin(roots[i][2]), 0, cos(roots[i][2]))
				_leg("leg%d" % i, from, from + d * 0.25 + Vector3(0, 0.16, 0), from + d * 0.46 + Vector3(0, -0.28, 0), 0.065, c1)
		"orbs":
			_part("body", "", Vector3(0, 0.4, 0), func():
				b(Vector3(0, 0.4, 0), 0.17, c1, 1.0, true)
				_eyes(0.43, 0.15, 0.06, 0.035, c2))
			for i in 9:
				var a = i * TAU / 9
				var p = Vector3(cos(a) * (0.34 + (i % 3) * 0.1), 0.4 + sin(a * 2.3) * 0.26, sin(a) * (0.34 + (i % 3) * 0.1))
				_part("float%d" % i, "body", p, func():
					b(p, 0.07 + (i % 2) * 0.035, c1 if i % 3 else c2, 1.0, true)
					l(p, p * 0.6 + Vector3(0, 0.16, 0), 0.025, c1.darkened(0.3)))
