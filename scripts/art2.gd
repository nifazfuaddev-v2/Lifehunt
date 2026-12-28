extends RefCounted
# Drawings for the monsters and bosses of Acts 4 and 5. "v" is the view node.

const INK = Color(0.03, 0.02, 0.04)
const BONE = Color(0.93, 0.9, 0.8)
const RED = Color(0.9, 0.15, 0.1)
const GOLD = Color(1.0, 0.82, 0.25)
const FLAME = Color(1.0, 0.55, 0.12)
const WOOD = Color(0.4, 0.28, 0.15)

static func _eyes(v, at, gap, color, r = 2.5):
	for i in [-1, 1]: v.draw_circle(at + Vector2(gap * i, 0), r, color)

static func _bird(v, s, c, k, t, d, height):
	var p = s + Vector2(0, -height + sin(t * 4) * 4) * 1.0
	var flap = sin(t * 9) * 12 * k
	for i in [-1, 1]:
		v._poly(p, [Vector2(0, -4) * k, Vector2(30 * i * k, -14 * k - flap), Vector2(24 * i * k, -flap * 0.4), Vector2(12 * i * k, 6 * k)], c)
	v._poly(p, [Vector2(-9, -6) * k, Vector2(9, -6) * k, Vector2(0, 18) * k], c.darkened(0.2))
	var head = p + Vector2(7 * d, -10) * k
	v.draw_circle(head, 7 * k, c.lightened(0.12))
	v._poly(head, [Vector2(3 * d, -3) * k, Vector2(14 * d, 1) * k, Vector2(3 * d, 4) * k], GOLD)
	_eyes(v, head + Vector2(2 * d, -2) * k, 2 * k, RED, 1.5 * k)

static func _flames(v, at, count, width, t, size = 5.0):
	for i in count:
		var x = -width / 2.0 + width * i / max(1, count - 1)
		var h = 8.0 + sin(t * 9 + i * 2) * 5
		v._poly(at + Vector2(x, 0), [Vector2(-size, 0), Vector2(0, -h - size), Vector2(size, 0)], FLAME)

static func monster(v, e, s, c, f, k):
	var t = v.world.time + e.id
	var d = 1.0 if f >= 0 else -1.0
	var walk = t * 9.0 if e.state == "chase" else 0.0
	match e.type:
		"mist":
			for i in 4: v.draw_circle(s + Vector2(sin(t * 2 + i) * 5, -8 - i * 9), 12 - i * 2, Color(c, 0.55))
			v.draw_circle(s + Vector2(0, -38), 8, Color(c, 0.9))
			_eyes(v, s + Vector2(0, -38), 3, INK, 1.8)
		"goat":
			for x in [-13, -6, 6, 13]: v.draw_line(s + Vector2(x, -12), s + Vector2(x, 0), c.darkened(0.35), 4)
			v._poly(s, [Vector2(-17, -26), Vector2(15, -28), Vector2(16, -11), Vector2(-15, -10)], c)
			var head = s + Vector2(20 * d, -28)
			v.draw_circle(head, 8, c.lightened(0.1))
			v.draw_arc(head + Vector2(-3 * d, -5), 10, PI, TAU, 12, BONE, 4)
			_eyes(v, head + Vector2(2 * d, -1), 2.5, RED, 1.5)
		"crow": _bird(v, s, c.lightened(0.1), 0.75, t, d, 62 if e.state == "leap" else 30)
		"thunderer":
			v._humanoid(s, k * 0.9, c.darkened(0.2), f, "", c, walk)
			for i in [-1, 1]:
				var drum = s + Vector2(20 * i, -30 + sin(t * 10 + i) * 4)
				v.draw_circle(drum, 8, Color(0.6, 0.25, 0.15))
				v.draw_circle(drum, 5, BONE)
		"cairn":
			for i in 4:
				var w = 26 - i * 4
				v._poly(s + Vector2(sin(t + i) * 2, -i * 15), [Vector2(-w, -2), Vector2(-w + 6, -16), Vector2(w - 4, -15), Vector2(w, -3)], c.darkened(0.2 - i * 0.07))
			_eyes(v, s + Vector2(0, -52), 6, Color(0.4, 1.0, 0.8), 3)
		"hollow_monk":
			v._poly(s, [Vector2(-13, 0), Vector2(13, 0), Vector2(7, -31), Vector2(-7, -31)], c)
			v.draw_circle(s + Vector2(0, -36), 8, Color(0.75, 0.62, 0.5))
			v.draw_circle(s + Vector2(0, -35), 4, INK)
			v.draw_arc(s + Vector2(12 * d, -22), 6, 0, TAU, 10, GOLD, 2)
		"ashling":
			var pulse = 1.0 + 0.08 * sin(t * 8)
			v.draw_circle(s + Vector2(0, -16), 14 * pulse, c.darkened(0.2))
			for i in 4: v.draw_line(s + Vector2(0, -16), s + Vector2(0, -16) + Vector2.from_angle(i * 1.7 + 0.4) * 13, FLAME, 2)
			_eyes(v, s + Vector2(0, -20), 4, Color(1, 0.9, 0.4))
		"keeper":
			v._humanoid(s, k * 0.9, c.darkened(0.2), f, "staff", Color(0.5, 0.42, 0.36), walk)
			_flames(v, s + Vector2(0, -46), 3, 16, t, 4)
		"fetter":
			v._humanoid(s, k * 0.95, c, f, "", c.lightened(0.2), walk)
			for side in [-1, 1]:
				for i in 5: v.draw_arc(s + Vector2(side * (16 + i * 3), -30 + i * 7 + sin(t * 3 + i) * 2), 4, 0, TAU, 8, Color(0.65, 0.65, 0.7), 2)
		"vulture": _bird(v, s, c, 0.85, t, d, 62 if e.state == "leap" else 28)
		"cinder":
			v._poly(s, [Vector2(-13, 0), Vector2(13, 0), Vector2(5, -32), Vector2(-5, -32)], Color(0.28, 0.14, 0.12))
			v.draw_circle(s + Vector2(0, -37), 8, c)
			_flames(v, s + Vector2(0, -2), 4, 22, t, 4)
		"scribe":
			var p = s + Vector2(0, -8 + sin(t * 3) * 3)
			v._poly(p, [Vector2(-12, 0), Vector2(12, 0), Vector2(6, -30), Vector2(-6, -30)], c)
			v.draw_circle(p + Vector2(0, -35), 8, BONE)
			_eyes(v, p + Vector2(0, -36), 3, INK)
			for i in 3: v.draw_rect(Rect2(p + Vector2(cos(t * 2 + i * 2.1) * 22 - 5, -28 + sin(t * 2 + i * 2.1) * 9), Vector2(10, 7)), BONE)

# returns false for bosses drawn elsewhere
static func boss(v, e, s, c, f):
	var t = v.world.time
	var d = 1.0 if f >= 0 else -1.0
	var sway = sin(t * 3.0)
	match e.type:
		"meghdanob":  # a giant made of monsoon cloud
			for i in [-1, 1]:
				for j in 3: v.draw_circle(s + Vector2(i * (36 + j * 9), -62 + j * 20 + sway * 4 * i), 17 - j * 2, c.darkened(0.15))
			for p in [[-24, -28, 26], [22, -26, 28], [0, -48, 36], [-16, -82, 22], [16, -84, 20], [0, -96, 22]]:
				v.draw_circle(s + Vector2(p[0], p[1] + sin(t * 2 + p[0]) * 3), p[2], c.darkened(0.05) if p[1] > -60 else c)
			_eyes(v, s + Vector2(0, -96), 9, Color(1, 1, 0.6), 4.5)
			v.draw_arc(s + Vector2(0, -86), 10, 0.4, PI - 0.4, 10, INK, 4)
		"jatadhari":
			v._poly(s, [Vector2(-20, 0), Vector2(20, 0), Vector2(11, -56), Vector2(-11, -56)], Color(0.75, 0.45, 0.2))
			v.draw_circle(s + Vector2(0, -68), 12, c)
			for i in 9:
				var x = -20 + i * 5
				v.draw_polyline(PackedVector2Array([s + Vector2(x * 0.4, -79), s + Vector2(x * 1.5, -56 + sin(t * 2 + i) * 4), s + Vector2(x * 2.2, -24 + sin(t * 2.4 + i) * 6)]), Color(0.3, 0.2, 0.12), 5)
			v.draw_circle(s + Vector2(0, -84), 9, Color(0.3, 0.2, 0.12))
			_eyes(v, s + Vector2(0, -68), 4, Color(1, 0.3, 0.2))
			v.draw_line(s + Vector2(28 * d, 0), s + Vector2(30 * d, -94), WOOD, 5)
		"bajpakhi":
			_bird(v, s, c, 2.3, t, d, 62)
			for i in 3:
				var at = s + Vector2(-30 + i * 30, -20)
				if int(t * 6 + i) % 3 == 0: v.draw_polyline(PackedVector2Array([at, at + Vector2(7, 9), at + Vector2(-3, 14), at + Vector2(5, 26)]), Color(1, 1, 0.5), 3)
		"kupi":  # bent old woman under a ring of lamps
			v._poly(s, [Vector2(-24, 0), Vector2(22, 0), Vector2(18 * d, -46), Vector2(-4 * d, -54)], Color(0.55, 0.5, 0.46))
			var head = s + Vector2(20 * d, -50)
			v.draw_circle(head, 11, Color(0.7, 0.55, 0.45))
			v.draw_arc(head + Vector2(0, -2), 11, PI, TAU, 12, BONE, 6)
			_eyes(v, head, 4, c, 2.5)
			v.draw_line(s + Vector2(30 * d, 0), s + Vector2(28 * d, -40), WOOD, 4)
			for i in 6:
				var at = s + Vector2(cos(t + i * TAU / 6) * 52, -48 + sin(t + i * TAU / 6) * 24)
				v.draw_circle(at, 9, Color(c, 0.25))
				_flames(v, at, 1, 0, t + i, 4)
		"shila":  # a cliff that stood up
			for i in [-1, 1]:
				v._poly(s + Vector2(i * 46, -30 + sway * 5 * i), [Vector2(-15, -20), Vector2(14, -24), Vector2(18, 14), Vector2(-12, 18)], c.darkened(0.15))
				v._poly(s + Vector2(i * 18, 0), [Vector2(-13, 0), Vector2(13, 0), Vector2(9, -28), Vector2(-9, -28)], c.darkened(0.3))
			v._poly(s, [Vector2(-38, -24), Vector2(36, -26), Vector2(44, -74), Vector2(14, -104), Vector2(-28, -96), Vector2(-44, -62)], c)
			v.draw_polyline(PackedVector2Array([s + Vector2(-20, -92), s + Vector2(-6, -70), s + Vector2(-16, -46), s + Vector2(0, -28)]), INK, 3)
			_eyes(v, s + Vector2(2, -78), 12, Color(0.4, 1.0, 0.8), 5)
			for i in 3: v.draw_circle(s + Vector2(-24 + i * 24, -103 + abs(i - 1) * 7), 8, Color(0.25, 0.45, 0.25))
		"toad":
			for i in [-1, 1]:
				v.draw_circle(s + Vector2(38 * i, -14), 18, c.darkened(0.2))
				v.draw_circle(s + Vector2(18 * i, -72), 13, c)
				v.draw_circle(s + Vector2(18 * i, -74), 7, GOLD)
				v.draw_circle(s + Vector2(18 * i, -74), 3, INK)
			v.draw_circle(s + Vector2(0, -36), 38, c)
			v.draw_circle(s + Vector2(0, -24), 24 + sway * 4, Color(0.8, 0.9, 0.7))
			v.draw_arc(s + Vector2(0, -58), 24, 0.2, PI - 0.2, 14, INK, 4)
			v._crown(s + Vector2(0, -88), GOLD)
			for i in 6: v.draw_line(s + Vector2(-50 + i * 20, -110 + fmod(t * 60 + i * 17, 40)), s + Vector2(-52 + i * 20, -100 + fmod(t * 60 + i * 17, 40)), Color(0.6, 0.8, 1.0, 0.7), 2)
		"kapalik":
			v._humanoid(s, 2.2, c, f, "", Color(0.6, 0.5, 0.45), t * 4.0)
			for i in 7:
				var at = s + Vector2(-21 + i * 7, -55 + sin(i * PI / 6.0) * 14)
				v.draw_circle(at, 5, BONE); v.draw_circle(at, 1.8, INK)
			v.draw_line(s + Vector2(34 * d, 0), s + Vector2(34 * d, -104), WOOD, 5)
			for i in [-9, 0, 9]: v.draw_line(s + Vector2(34 * d + i, -100), s + Vector2(34 * d + i, -118), Color(0.75, 0.77, 0.82), 3)
			v.draw_line(s + Vector2(34 * d - 9, -100), s + Vector2(34 * d + 9, -100), Color(0.75, 0.77, 0.82), 3)
			_eyes(v, s + Vector2(0, -83), 6, Color(1, 0.2, 0.1), 3)
		"jhor":  # a whirlwind with a face and flying hair
			for i in 9:
				var y = -8.0 - i * 13
				var w = 14 + i * 5
				v.draw_arc(s + Vector2(sin(t * 4 + i * 0.7) * 8, y), w, t * 5 + i, t * 5 + i + 4.6, 20, Color(c.lightened(i * 0.04), 0.9), 7)
			var head = s + Vector2(sin(t * 4 + 6) * 8, -112)
			for i in 8: v.draw_polyline(PackedVector2Array([head + Vector2(-8 + i * 2, -10), head + Vector2(-40 * d + i * 6, -22 + sin(t * 5 + i) * 8), head + Vector2(-70 * d + i * 9, -12 + sin(t * 4 + i) * 14)]), INK, 4)
			v.draw_circle(head, 15, Color(0.7, 0.74, 0.9))
			_eyes(v, head, 6, Color(1, 1, 0.5), 4)
			v.draw_circle(head + Vector2(0, 8), 4, INK)
		"warden_gate":
			for i in [-1, 1]:
				v.draw_line(s + Vector2(52 * i, 0), s + Vector2(52 * i, -110), Color(0.2, 0.18, 0.2), 11)
				v.draw_circle(s + Vector2(52 * i, -114), 8, FLAME)
			v._humanoid(s, 2.7, c, f, "", c.lightened(0.2), t * 4.0)
			v._poly(s + Vector2(30 * d, -20), [Vector2(-16, -44), Vector2(16, -44), Vector2(16, -8), Vector2(0, 10), Vector2(-16, -8)], Color(0.45, 0.42, 0.5))
			v.draw_circle(s + Vector2(30 * d, -46), 6, GOLD)
		"chita":
			_flames(v, s + Vector2(0, 0), 9, 84, t, 9)
			v._poly(s, [Vector2(-24, -6), Vector2(24, -6), Vector2(10, -66), Vector2(-10, -66)], c.darkened(0.25))
			v.draw_circle(s + Vector2(0, -78), 12, Color(0.95, 0.75, 0.55))
			_flames(v, s + Vector2(0, -86), 5, 30, t + 2, 6)
			_eyes(v, s + Vector2(0, -78), 4, RED)
			for i in [-1, 1]:
				var hand = s + Vector2(40 * i, -52 + sway * 7 * i)
				v.draw_line(s + Vector2(9 * i, -60), hand, c, 5)
				_flames(v, hand, 1, 0, t + i, 7)
		"shakun":
			_bird(v, s, c, 2.5, t, d, 58)
			v._crown(s + Vector2(17 * d, -98), GOLD)
			for i in 4: v.draw_line(s + Vector2(-27 + i * 18, -4), s + Vector2(-24 + i * 18, 2), BONE, 5)
		"jora":
			v._poly(s, [Vector2(-28, 0), Vector2(28, 0), Vector2(20, -52), Vector2(-20, -52)], Color(0.25, 0.22, 0.3))
			for i in 4: v.draw_line(s + Vector2(-13, -44 + i * 10), s + Vector2(13, -44 + i * 10), c, 3)
			for i in [-1, 1]:
				var head = s + Vector2(22 * i, -76 + sin(t * 3 + i) * 6)
				v.draw_line(s + Vector2(9 * i, -50), head, c.darkened(0.2), 6)
				v.draw_circle(head, 17, c)
				_eyes(v, head + Vector2(0, -2), 6, INK, 4.5)
				_eyes(v, head + Vector2(0, -2), 6, Color(0.4, 0.85, 1.0) if i < 0 else RED, 2)
				for j in 4: v.draw_line(head + Vector2(-8 + j * 5, 9), head + Vector2(-8 + j * 5, 15), INK, 2)
		"lekhok":
			var p = s + Vector2(0, -12 + sway * 3)
			v._poly(p, [Vector2(-30, 10), Vector2(30, 10), Vector2(16, -62), Vector2(-16, -62)], c)
			v.draw_circle(p + Vector2(0, -76), 13, BONE)
			v._poly(p + Vector2(0, -88), [Vector2(-16, 4), Vector2(-10, -16), Vector2(10, -16), Vector2(16, 4)], INK)
			_eyes(v, p + Vector2(0, -76), 5, RED, 3)
			v._poly(p + Vector2(-34 * d, -34), [Vector2(-18, -13), Vector2(18, -13), Vector2(18, 13), Vector2(-18, 13)], Color(0.75, 0.15, 0.1))
			for i in 3: v.draw_line(p + Vector2(-34 * d - 11, -40 + i * 7), p + Vector2(-34 * d + 11, -40 + i * 7), BONE, 2)
			v.draw_line(p + Vector2(28 * d, -20), p + Vector2(46 * d, -78), GOLD, 4)
		"shikol":
			v._humanoid(s, 2.7, c, f, "", c.lightened(0.15), t * 4.0)
			v._crown(s + Vector2(0, -116), Color(0.7, 0.7, 0.76))
			_eyes(v, s + Vector2(0, -101), 7, FLAME, 3.5)
			for side in [-1, 1]:
				for i in 9:
					v.draw_arc(s + Vector2(side * (26 + i * 6), -56 + i * 6 + sin(t * 4 + i * 0.6) * 6), 6, 0, TAU, 10, Color(0.68, 0.68, 0.74), 3)
				v.draw_circle(s + Vector2(side * 82, sin(t * 4 + 5.4) * 6), 13, Color(0.22, 0.22, 0.26))
		"mashan":  # ash-white, seated on the pyre
			for i in 3: v.draw_line(s + Vector2(-44, -4 - i * 7), s + Vector2(44, -12 + i * 4), WOOD.darkened(0.3), 8)
			_flames(v, s + Vector2(0, -14), 8, 74, t, 8)
			v._humanoid(s + Vector2(0, -20), 2.4, c, f, "", c.lightened(0.3))
			for i in 3: v.draw_line(s + Vector2(-10, -106 + i * 4), s + Vector2(10, -106 + i * 4), BONE, 2)
			v.draw_circle(s + Vector2(0, -102), 3, RED)
			_eyes(v, s + Vector2(0, -110), 7, FLAME, 3)
		"first":  # the First Hunter: antlers, a great bow, a cloak of what it has taken
			for i in 7: v._poly(s + Vector2(-d * 16, -62), [Vector2(0, -12), Vector2(-d * (30 + i * 6), i * 11 - 6 + sin(t * 3 + i) * 7), Vector2(0, 6 + i * 4)], Color(0.14, 0.04, 0.08, 0.9))
			v._humanoid(s, 2.5, c, f, "", INK.lightened(0.12), t * 6.0)
			for i in [-1, 1]:
				var base = s + Vector2(9 * i, -106)
				v.draw_polyline(PackedVector2Array([base, base + Vector2(17 * i, -18), base + Vector2(15 * i, -40)]), BONE, 4)
				v.draw_line(base + Vector2(17 * i, -18), base + Vector2(32 * i, -24), BONE, 3)
				v.draw_line(base + Vector2(16 * i, -29), base + Vector2(27 * i, -42), BONE, 3)
			_eyes(v, s + Vector2(0, -94), 6, Color(1, 0.15, 0.2), 4)
			var hand = s + Vector2(40 * d, -54)
			v.draw_arc(hand, 46, -1.3 if d > 0 else PI - 1.3, 1.3 if d > 0 else PI + 1.3, 18, BONE, 6)
			v.draw_line(hand + Vector2(-34 * d, 0), hand + Vector2(58 * d, 0), GOLD, 3)
			v._poly(hand + Vector2(58 * d, 0), [Vector2(0, -7), Vector2(13 * d, 0), Vector2(0, 7)], RED)
		_: return false
	return true
