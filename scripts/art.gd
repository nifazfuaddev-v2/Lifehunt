extends RefCounted
# Drawings for the monsters and bosses of Acts 2 and 3. "v" is the view node.

const INK = Color(0.03, 0.02, 0.04)
const BONE = Color(0.93, 0.9, 0.8)
const RED = Color(0.9, 0.15, 0.1)
const GOLD = Color(1.0, 0.82, 0.25)

static func _eyes(v, at, gap, color, r = 2.5):
	for i in [-1, 1]: v.draw_circle(at + Vector2(gap * i, 0), r, color)

# a snake body swaying up from a coil
static func _serpent(v, s, c, k, hood, t, d):
	for i in 3:
		v.draw_circle(s + Vector2(0, -7 - i * 5) * k, (17 - i * 3) * k, c.darkened(0.25 - i * 0.08))
	var head = s + Vector2(sin(t * 3.0) * 5 + 4 * d, -48) * k
	var neck = PackedVector2Array([s + Vector2(0, -18) * k, s + Vector2(-8 * d, -30) * k, head])
	v.draw_polyline(neck, c, 9 * k)
	if hood: v._poly(head, [Vector2(-18, -2) * k, Vector2(0, -20) * k, Vector2(18, -2) * k, Vector2(0, 12) * k], c.lightened(0.1))
	v.draw_circle(head, 7 * k, c.lightened(0.15))
	_eyes(v, head + Vector2(0, -2) * k, 3 * k, GOLD, 1.8 * k)
	v.draw_line(head + Vector2(0, 5) * k, head + Vector2(3 * d, 14 + sin(t * 9) * 3) * k, RED, 1.5)

static func monster(v, e, s, c, f, k):
	var t = v.world.time + e.id
	var d = 1.0 if f >= 0 else -1.0
	var walk = t * 9.0 if e.state == "chase" else 0.0
	match e.type:
		"mamdo":
			v._humanoid(s, k * 0.9, c, f, "", BONE, walk)
			v.draw_line(s + Vector2(-9, -34) * k, s + Vector2(9, -30) * k, c.darkened(0.3), 3)
		"kite":
			var p = s + Vector2(0, -30 + sin(t * 4) * 4)
			if e.state == "leap": p += Vector2(0, -30)
			var flap = sin(t * 12) * 10
			for i in [-1, 1]: v._poly(p, [Vector2(0, -4), Vector2(26 * i, -12 - flap), Vector2(14 * i, 4)], c)
			v.draw_circle(p, 8, c.darkened(0.2))
			v._poly(p + Vector2(7 * d, -5), [Vector2(0, -3), Vector2(9 * d, 1), Vector2(0, 3)], GOLD)
		"dacoit":
			v._humanoid(s, k * 0.95, c, f, "sword", Color(0.5, 0.4, 0.4), walk)
			v.draw_line(s + Vector2(-9, -40) * k, s + Vector2(9, -40) * k, RED, 4)
		"scarecrow":
			v.draw_line(s, s + Vector2(0, -54), Color(0.45, 0.3, 0.18), 6)
			v._poly(s, [Vector2(-20, -10), Vector2(20, -10), Vector2(12, -46), Vector2(-12, -46)], c)
			v.draw_line(s + Vector2(-32, -40 + sin(t * 2) * 4), s + Vector2(32, -40 - sin(t * 2) * 4), Color(0.45, 0.3, 0.18), 5)
			v.draw_circle(s + Vector2(0, -60), 13, Color(0.8, 0.65, 0.35))
			_eyes(v, s + Vector2(0, -61), 5, INK, 3)
		"haunt":
			for i in 5: v.draw_line(s + Vector2(0, -24), s + Vector2(-24 + i * 12, -48 - (i % 2) * 8), Color(0.3, 0.22, 0.14), 4)
			v._poly(s, [Vector2(-11, 0), Vector2(11, 0), Vector2(6, -34), Vector2(-6, -34)], c)
			_eyes(v, s + Vector2(0, -26), 4, Color(1, 0.9, 0.3))
		"taxman":
			var p = s + Vector2(0, -8 + sin(t * 3) * 3)
			v._humanoid(p, k * 0.9, Color(c, 0.85), f, "", Color(0.85, 0.85, 0.75))
			v.draw_rect(Rect2(p + Vector2(10 * d - 8, -34), Vector2(16, 12)), Color(0.75, 0.15, 0.1))  # ledger
		"adder": _serpent(v, s, c, k * 0.8, false, t, d)
		"eel":
			var pts = PackedVector2Array()
			for i in 7: pts.append(s + Vector2((i - 3) * 7 * d, -26 + sin(t * 6 + i) * 6))
			v.draw_polyline(pts, c, 8)
			v.draw_circle(pts[6], 7, c.lightened(0.2))
			v.draw_circle(pts[6], 14, Color(c, 0.2))
			_eyes(v, pts[6], 3, INK, 1.8)
		"shellback":
			for i in [-1, 1]: v.draw_line(s + Vector2(16 * i, -14), s + Vector2(20 * i, 0), c.darkened(0.3), 8)
			v._poly(s, [Vector2(-28, -10), Vector2(-22, -38), Vector2(0, -50), Vector2(22, -38), Vector2(28, -10)], c)
			for i in 3: v.draw_arc(s + Vector2(0, -12), 10 + i * 10, PI, TAU, 12, c.lightened(0.2), 2)
			v.draw_circle(s + Vector2(30 * d, -16), 8, Color(0.55, 0.65, 0.45))
		"drummer":
			v._humanoid(s, k * 0.9, c.darkened(0.2), f, "", BONE, walk)
			var drum = s + Vector2(0, -18)
			v.draw_circle(drum, 11, Color(0.6, 0.25, 0.15))
			v.draw_circle(drum, 8, BONE)
			var beat = abs(sin(t * 8)) * 6
			for i in [-1, 1]: v.draw_line(drum + Vector2(18 * i, -16 + beat), drum + Vector2(5 * i, -4), BONE, 2.5)
		"mender":
			v._poly(s, [Vector2(-13, 0), Vector2(13, 0), Vector2(6, -30), Vector2(-6, -30)], c.darkened(0.2))
			v.draw_circle(s + Vector2(0, -36), 8, c)
			v.draw_circle(s + Vector2(0, -52 + sin(t * 3) * 3), 5, Color.WHITE)
			v.draw_circle(s + Vector2(0, -52 + sin(t * 3) * 3), 10, Color(1, 0.8, 0.9, 0.3))
		"rotcap":
			v.draw_rect(Rect2(s + Vector2(-7, -22), Vector2(14, 22)), Color(0.8, 0.75, 0.65))
			v._poly(s, [Vector2(-22, -20), Vector2(-14, -38), Vector2(0, -44), Vector2(14, -38), Vector2(22, -20)], c)
			for i in 3: v.draw_circle(s + Vector2(-10 + i * 10, -30 - (i % 2) * 5), 3, Color(0.85, 1.0, 0.5))
			_eyes(v, s + Vector2(0, -12), 3, INK, 2)

# returns false for bosses that view.gd draws itself
static func boss(v, e, s, c, f):
	var t = v.world.time
	var d = 1.0 if f >= 0 else -1.0
	var sway = sin(t * 3.0)
	match e.type:
		"mamdo":  # grave walker in a trailing shroud
			v._humanoid(s, 2.2, c.darkened(0.15), f, "", BONE, t * 5.0)
			for i in 4: v.draw_polyline(PackedVector2Array([s + Vector2(-18 + i * 12, -60), s + Vector2(-34 * d + i * 6, -34 + sin(t * 3 + i) * 8), s + Vector2(-46 * d + i * 8, -10)]), Color(c, 0.8), 6)
			_eyes(v, s + Vector2(0, -82), 7, Color(0.3, 1.0, 0.5), 4)
		"gechho":  # hanging from her own branch
			var p = s + Vector2(sway * 9, -18)
			v.draw_line(s + Vector2(-46, -118), s + Vector2(46, -112), Color(0.3, 0.2, 0.12), 9)
			v.draw_line(s + Vector2(0, -115), p + Vector2(0, -68), INK, 3)
			v._poly(p, [Vector2(-18, 0), Vector2(18, 0), Vector2(9, -48), Vector2(-9, -48)], Color(0.75, 0.2, 0.2))
			v.draw_circle(p + Vector2(0, -60), 11, c)
			for i in 6: v.draw_line(p + Vector2(-8 + i * 3, -68), p + Vector2(-20 + i * 8, -26 + sin(t * 2 + i) * 4), INK, 3)
			_eyes(v, p + Vector2(0, -60), 4, Color(1, 0.95, 0.4))
		"overseer":  # indigo-stained foreman with a whip
			v._humanoid(s, 2.3, c, f, "", Color(0.45, 0.5, 0.8), t * 5.0)
			v._poly(s + Vector2(0, -96), [Vector2(-22, 6), Vector2(22, 6), Vector2(11, 0), Vector2(8, -14), Vector2(-8, -14), Vector2(-11, 0)], Color(0.85, 0.8, 0.65))
			var pts = PackedVector2Array([s + Vector2(26 * d, -46)])
			for i in 8: pts.append(s + Vector2((34 + i * 8) * d, -46 + sin(t * 7 + i * 0.8) * 14 + i * 3))
			v.draw_polyline(pts, Color(0.25, 0.15, 0.1), 3.5)
		"raghu":  # dacoit king on stilts of swagger, two blades
			v._humanoid(s, 2.1, c, f, "sword", Color(0.6, 0.42, 0.32), t * 8.0)
			v.draw_line(s + Vector2(-30 * d, -44), s + Vector2(-52 * d, -82), Color(0.82, 0.84, 0.9), 6)
			v.draw_line(s + Vector2(-16, -82), s + Vector2(16, -82), Color(0.95, 0.75, 0.2), 8)
			v.draw_arc(s + Vector2(0, -72), 9, 0.3, PI - 0.3, 10, INK, 4)
		"moni":  # treasure keeper among seven jars
			v.draw_circle(s + Vector2(0, -36), 36, c.darkened(0.25))
			v.draw_circle(s + Vector2(0, -78), 17, c)
			v._crown(s + Vector2(0, -96), GOLD)
			_eyes(v, s + Vector2(0, -80), 6, INK, 3)
			for i in 7:
				var a = t * 0.8 + i * TAU / 7
				var at = s + Vector2(cos(a) * 56, -34 + sin(a) * 22)
				v._poly(at, [Vector2(-7, 8), Vector2(7, 8), Vector2(10, -3), Vector2(4, -10), Vector2(-4, -10), Vector2(-10, -3)], Color(0.75, 0.45, 0.2))
				v.draw_circle(at + Vector2(0, -10), 3.5, GOLD)
		"baghui":  # man-tiger on all fours, then rearing
			for x in [-30, -14, 16, 32]: v.draw_line(s + Vector2(x, -30), s + Vector2(x + sway * 4, 0), c.darkened(0.2), 9)
			v._poly(s, [Vector2(-40, -48), Vector2(34, -54), Vector2(38, -24), Vector2(-36, -22)], c)
			for i in 6: v.draw_line(s + Vector2(-28 + i * 11, -51), s + Vector2(-32 + i * 11, -30), INK, 4)
			var head = s + Vector2(46 * d, -60)
			for i in [-1, 1]: v._poly(head + Vector2(11 * i, -14), [Vector2(-6, 4), Vector2(6, 4), Vector2(0, -10)], c)
			v.draw_circle(head, 18, c.lightened(0.1))
			_eyes(v, head + Vector2(0, -4), 7, Color(0.8, 1.0, 0.3), 3.5)
			v.draw_line(head + Vector2(-6, 8), head + Vector2(6, 8), BONE, 4)
			v.draw_polyline(PackedVector2Array([s + Vector2(-38 * d, -40), s + Vector2(-60 * d, -50 + sway * 8), s + Vector2(-58 * d, -74)]), c, 7)
		"caller":  # a well full of mouths
			v._poly(s, [Vector2(-34, -4), Vector2(34, -4), Vector2(30, -26), Vector2(-30, -26)], Color(0.4, 0.35, 0.32))
			for i in 6:
				var at = s + Vector2(sin(t * 1.6 + i * 1.1) * 30, -38 - i * 15)
				v.draw_circle(at, 15 - i, Color(c, 0.7))
				_eyes(v, at + Vector2(0, -3), 4, INK, 2)
				v.draw_circle(at + Vector2(0, 5), 3 + abs(sin(t * 7 + i)) * 3, INK)
		"zamindar":  # the blood landlord on his floating chair
			var p = s + Vector2(0, -16 + sway * 4)
			v._poly(p, [Vector2(-34, -16), Vector2(34, -16), Vector2(30, -82), Vector2(0, -96), Vector2(-30, -82)], Color(0.45, 0.28, 0.12))
			v._poly(p, [Vector2(-22, -10), Vector2(22, -10), Vector2(12, -62), Vector2(-12, -62)], c)
			v.draw_circle(p + Vector2(0, -74), 13, Color(0.82, 0.78, 0.74))
			v.draw_line(p + Vector2(-10, -68), p + Vector2(-18, -62), INK, 3); v.draw_line(p + Vector2(10, -68), p + Vector2(18, -62), INK, 3)
			_eyes(v, p + Vector2(0, -77), 5, RED, 3)
			v._crown(p + Vector2(0, -90), RED)
			for i in 5: v.draw_circle(p + Vector2(-24 + i * 12, fmod(t * 30 + i * 13, 24) - 8), 2.5, RED)
		"karkat":
			for i in [-1, 1]:
				for j in 3: v.draw_line(s + Vector2(20 * i, -24), s + Vector2((52 + j * 8) * i, -4 + j * 6), c.darkened(0.3), 7)
				var claw = s + Vector2(52 * i, -58 + sin(t * 3 + i) * 8)
				v.draw_line(s + Vector2(26 * i, -36), claw, c, 10)
				v.draw_circle(claw, 17, c.lightened(0.1))
				v.draw_line(claw, claw + Vector2(10 * i, -18), INK, 4)
			v._poly(s, [Vector2(-44, -20), Vector2(-24, -58), Vector2(24, -58), Vector2(44, -20), Vector2(0, -6)], c)
			for i in 5: v.draw_circle(s + Vector2(-24 + i * 12, -38 - (i % 2) * 8), 4, BONE)
			_eyes(v, s + Vector2(0, -64), 10, GOLD, 4)
		"moulder":
			var p = s + Vector2(0, -6)
			v._poly(p, [Vector2(-28, 4), Vector2(28, 4), Vector2(10, -60), Vector2(-10, -60)], Color(0.25, 0.2, 0.25))
			v.draw_circle(p + Vector2(0, -68), 12, c)
			v._poly(p + Vector2(0, -76), [Vector2(-30, 2), Vector2(-16, -20), Vector2(0, -28), Vector2(16, -20), Vector2(30, 2)], Color(0.6, 0.3, 0.65))
			_eyes(v, p + Vector2(0, -68), 4, Color(0.8, 1.0, 0.3))
			v.draw_line(p + Vector2(26 * d, 2), p + Vector2(30 * d, -80), Color(0.4, 0.28, 0.15), 5)
			for i in 7: v.draw_circle(p + Vector2(sin(t * 1.5 + i) * 44, -20 - fmod(t * 18 + i * 17, 90)), 3, Color(0.75, 1.0, 0.4, 0.6))
		"kalnagini": _serpent(v, s, c, 2.1, true, t, d)
		"pearl":
			v._poly(s, [Vector2(-46, -14), Vector2(-30, 4), Vector2(30, 4), Vector2(46, -14), Vector2(0, -24)], Color(0.55, 0.45, 0.6))
			var lid = 14 + sway * 5
			v._poly(s + Vector2(0, -28 - lid), [Vector2(-46, 10), Vector2(-34, -30), Vector2(0, -50), Vector2(34, -30), Vector2(46, 10), Vector2(0, -2)], Color(0.65, 0.52, 0.7))
			v.draw_circle(s + Vector2(0, -34), 22, Color(c, 0.35))
			v.draw_circle(s + Vector2(0, -34), 15, c)
			_eyes(v, s + Vector2(0, -36), 5, INK)
		"hawker":
			v._humanoid(s, 2.2, Color(0.4, 0.3, 0.22), f, "", c, t * 4.0)
			v.draw_line(s + Vector2(-38, -76 + sway * 5), s + Vector2(38, -76 - sway * 5), GOLD, 4)
			for i in [-1, 1]:
				var pan = s + Vector2(38 * i, -50 - sway * 5 * i)
				v.draw_line(s + Vector2(38 * i, -76 - sway * 5 * i), pan, BONE, 1.5)
				v._poly(pan, [Vector2(-11, 0), Vector2(11, 0), Vector2(0, 8)], GOLD)
				v.draw_circle(pan + Vector2(0, -3), 4, BONE)
			for i in 4: v.draw_line(s + Vector2(-14 + i * 9, -52), s + Vector2(-12 + i * 9, -36), BONE, 3)
		"andha":
			v._poly(s, [Vector2(-52, -12), Vector2(-34, 8), Vector2(34, 8), Vector2(52, -12)], Color(0.3, 0.2, 0.14))
			v._humanoid(s + Vector2(0, -6), 2.1, c, f, "", Color(0.6, 0.65, 0.7))
			v.draw_line(s + Vector2(-9, -86), s + Vector2(9, -86), BONE, 6)
			v.draw_line(s + Vector2(30 * d, 10), s + Vector2(18 * d, -100), Color(0.45, 0.32, 0.18), 5)
			v.draw_circle(s + Vector2(18 * d, -104), 8, Color(0.6, 0.9, 1.0, 0.8))
		"mani":
			_serpent(v, s, c, 2.3, true, t, d)
			var jewel = s + Vector2(0, -150 + sway * 4)
			v.draw_circle(jewel, 17, Color(0.6, 1.0, 0.85, 0.3))
			v._poly(jewel, [Vector2(0, -11), Vector2(8, 0), Vector2(0, 11), Vector2(-8, 0)], Color(0.7, 1.0, 0.9))
		"kaalnaag":
			for i in [-2, -1, 1, 2]:
				_serpent(v, s + Vector2(i * 24, -6 + abs(i) * 4), c.darkened(0.15), 1.5, true, t + i, d)
			_serpent(v, s + Vector2(0, 6), c, 2.4, true, t, d)
			v._crown(s + Vector2(sway * 12, -140), GOLD)
		_: return false
	return true
