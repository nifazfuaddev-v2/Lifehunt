extends Node2D
const Hubs = preload("res://scripts/hubs.gd")
const Q = preload("res://scripts/quests.gd")
# Isometric rendering. Everything is drawn from shapes, so the game needs no art files.

const D = preload("res://scripts/data.gd")
const Hero = preload("res://scripts/hero.gd")
const TW = 36.0  # half tile width
const TH = 18.0  # half tile height
const Art = preload("res://scripts/art.gd")
const Art2 = preload("res://scripts/art2.gd")
const World = preload("res://scripts/world.gd")
const WALL_H = 26.0
const View3D = preload("res://scripts/view3d.gd")
var three: Node3D

var world = null
var cam = Vector2()
var font
var light

func _ready():
	three = View3D.new()
	add_child(three)
	font = ThemeDB.fallback_font
	# soft darkness around the edges, as if lit by the hunter's lamp
	var g = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.62, 1.0])
	g.colors = PackedColorArray([Color(0.01, 0.02, 0.06, 0.0), Color(0.01, 0.02, 0.06, 0.0), Color(0.01, 0.02, 0.06, 0.55), Color(0.01, 0.02, 0.06, 0.86)])
	light = GradientTexture2D.new()
	light.gradient = g
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.5)
	light.fill_to = Vector2(1.0, 0.5)
	light.width = 256
	light.height = 256

static func iso(p):
	return Vector2((p.x - p.y) * TW, (p.x + p.y) * TH)

static func uniso(s):
	return Vector2(s.x / TW + s.y / TH, s.y / TH - s.x / TW) * 0.5

func mouse_world():
	if View3D.covers(world): return three.mouse_world()
	return uniso(get_viewport().get_mouse_position() - cam)

func _process(dt):
	var on = world != null and world.local != null and View3D.covers(world)
	three.visible = on
	if on: three.sync(world, min(dt, 0.05), world.shake)
	elif three.built != null: three.clear()
	queue_redraw()

func _draw():
	if world == null or world.local == null: return
	if View3D.covers(world):
		_overlay()
		return
	var size = get_viewport_rect().size
	var me = world.local
	cam = size / 2.0 - iso(me.pos) + Vector2(0, 10)
	if world.shake > 0:
		cam += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * world.shake * 30.0
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.1, 0.13))
	var reach = int(size.x / (TW * 2) + size.y / (TH * 2)) / 2 + 4
	var cx = int(me.pos.x); var cy = int(me.pos.y)
	var things = []
	var floor_color = world.area.floor
	for y in range(max(0, cy - reach), min(world.H, cy + reach)):
		for x in range(max(0, cx - reach), min(world.W, cx + reach)):
			var s = iso(Vector2(x, y)) + cam
			if s.x < -80 or s.x > size.x + 80 or s.y < -80 or s.y > size.y + 80: continue
			if world.grid[y * world.W + x] == 1:
				var h = (x * 73 + y * 151) % 17
				var c = floor_color.darkened(0.03 * (h % 4))
				draw_colored_polygon(PackedVector2Array([s, s + Vector2(TW, TH), s + Vector2(0, TH * 2), s + Vector2(-TW, TH)]), c)
				if h == 3: draw_circle(s + Vector2(-6, TH + 2), 2.5, c.lightened(0.15))
				if h == 9: draw_line(s + Vector2(2, TH - 3), s + Vector2(12, TH + 3), c.darkened(0.25), 1.5)
				if h in [1, 12]: _grass(s + Vector2(h - 6, TH + 4), c.lightened(0.18))
				if h == 6 and (x + y) % 3 == 0: draw_circle(s + Vector2(8, TH + 6), 2, Color(0.95, 0.55, 0.3))
			elif _touches_floor(x, y):
				things.append([x + y + 1.0, "wall", Vector2(x, y)])
			else:
				_water(s, x, y)
	for z in world.zones: _draw_zone(z)
	for f in world.fx:
		if f.kind in ["ring", "arc", "boom"]: _draw_fx(f)
	for e in world.enemies: things.append([e.pos.x + e.pos.y, "enemy", e])
	for z in world.zones:
		if z.has("totem"): things.append([z.pos.x + z.pos.y, "totem", z])
	for d in world.drops: things.append([d.pos.x + d.pos.y - 0.3, "drop", d])
	for l in world.props:
		if not l.kind in ["waypoint", "checkpoint", "chest", "rare_chest", "vault_chest"]: things.append([l.pos.x + l.pos.y, "offering", l])
	if world.portal != null:
		things.append([world.portal.x + world.portal.y, "npc", [world.portal, "Portal", Color(0.6, 0.4, 1.0)]])
	for p in world.players.values(): things.append([p.pos.x + p.pos.y, "hero", p])
	# oil lamps in the corners of every clearing
	for r in world.rooms:
		for q in [r.position, Vector2i(r.end.x - 1, r.position.y), Vector2i(r.position.x, r.end.y - 1), r.end - Vector2i.ONE]:
			var at = Vector2(q) + Vector2(0.5, 0.5)
			if at.distance_to(me.pos) < reach and not world.solid(at): things.append([at.x + at.y, "lamp", at])
	things.sort_custom(func(a, b): return a[0] < b[0])
	for t in things:
		match t[1]:
			"wall": _draw_wall(t[2])
			"enemy": _draw_enemy(t[2])
			"hero": _draw_hero(t[2])
			"lamp": _draw_lamp(t[2])
			"drop": _draw_drop(t[2])
			"npc": _draw_npc(t[2])
			"totem": _draw_totem(t[2])
			"offering": _draw_offering(t[2])
	for s in world.shots: _draw_shot(s)
	for f in world.fx:
		if f.kind in ["beam", "burst"]: _draw_fx(f)
	_draw_fireflies(size)
	var reach_px = size.length() * 1.15
	draw_texture_rect(light, Rect2(size / 2.0 - Vector2(reach_px, reach_px * 0.75) / 2.0, Vector2(reach_px, reach_px * 0.75)), false)
	_frame(size, reach_px)
	for t in world.texts:
		var p = iso(t.pos) + cam + Vector2(0, -44 - (0.9 - t.t) * 40)
		var fs = 22 if t.big else 15
		_label(p, t.text, t.color, fs)

# names, life bars and numbers drawn flat over the 3D picture
func _overlay():
	var me = world.local
	for e in world.enemies:
		if e.boss or e.pos.distance_to(me.pos) > 16.0: continue
		if e.hp < e.max or e.rare:
			var p = three.head_point(e)
			if e.hp < e.max: _bar(p, 40.0, e.hp / e.max)
			if e.rare: _label(p + Vector2(0, -6), e.name if e.beast else " ".join(e.mods) + " " + e.name, Color(1.0, 0.55, 0.7) if e.beast else Color(1, 0.88, 0.35), 14 if e.beast else 13)
	for p in world.players.values():
		if p.down:
			var s = three.project(p.pos, 0.9)
			if p.revive > 0: draw_arc(s, 14, -PI / 2, -PI / 2 + TAU * p.revive / 2.5, 24, Color(0.5, 1.0, 0.5), 4)
			_label(s + Vector2(0, -20), "DOWN - " + p.hero.char_name, Color(1, 0.4, 0.35), 14)
		elif p != me:
			_label(three.project(p.pos, 2.25), p.hero.char_name, Color(0.6, 1.0, 0.7), 13)
	for d in world.drops:
		if d.has("gold"): continue
		var c = Hero.RARITY_COLORS[d.item.rarity]
		if d.item.slot == "charm": c = Color(0.5, 1.0, 0.75)
		if d.pos.distance_to(me.pos) < 9.0: _label(three.project(d.pos, 0.75), d.item.name, c, 13)
	if world.is_town:
		for n in world.npcs:
			var near = n.pos.distance_to(me.pos) < 4.0
			var tone = Color(1.0, 0.85, 0.5) if n.role != "" else (Color(0.85, 0.95, 0.8) if not n.topics.is_empty() else Color(0.75, 0.72, 0.68))
			_label(three.project(n.pos, 2.25 if n.model != "npc_child" else 1.75), n.title if n.role != "" else n.name, tone, 15)
			if near and n.role != "": _label(three.project(n.pos, 2.55), n.name, Color(0.75, 0.72, 0.68), 12)
			elif near: _label(three.project(n.pos, 2.55 if n.model != "npc_child" else 2.05), n.title, Color(0.75, 0.72, 0.68), 12)
			var mark = _quest_mark(world, n)
			if mark != "": _label(three.project(n.pos, 3.0), mark, Color(0.45, 1.0, 0.45) if mark == "?" else Color(1.0, 0.82, 0.25), 28)
		_label(three.project(Hubs.WAYPOINT, 2.7), "Waypoint", Color(0.55, 0.8, 1.0), 15)
		_label(three.project(Hubs.DRUM, 2.2), "Hunt Drum", Color(1.0, 0.55, 0.45), 15)
		_label(three.project(Hubs.STASH, 1.8), "Stash", Color(1.0, 0.82, 0.35), 15)
	if world.portal != null: _label(three.project(world.portal, 2.4), "Portal", Color(0.8, 0.65, 1.0), 14)
	for l in world.props:
		if l.pos.distance_to(me.pos) >= 9.0: continue
		var tag = ""
		match l.kind:
			"waypoint": tag = "Waypoint"
			"checkpoint": tag = "Checkpoint"
			"rare_chest": tag = "" if l.used else "Ancient chest"
			"chest": tag = "" if l.used else "Chest"
			"vault_chest": tag = "" if l.used else "Reliquary"
			"track": tag = "" if l.used else "Track"
			_: tag = "" if l.used else "Offering lamp"
		if tag != "": _label(three.project(l.pos, 2.4 if l.kind in ["waypoint", "checkpoint"] else 1.3), tag, Color(1.0, 0.82, 0.3) if l.kind == "rare_chest" else Color(0.7, 0.87, 1.0) if l.kind in ["waypoint", "checkpoint"] else Color(1.0, 0.85, 0.5), 13)
	for t in world.texts:
		var p = three.project(t.pos, 1.8) + Vector2(0, -(0.9 - t.t) * 40)
		_label(p, t.text, t.color, 22 if t.big else 15)

func _label(p, text, color, fs = 15):
	var w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string_outline(font, p - Vector2(w / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, color.a))
	draw_string(font, p - Vector2(w / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)

func _touches_floor(x, y):
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var nx = x + dx; var ny = y + dy
			if nx >= 0 and ny >= 0 and nx < world.W and ny < world.H and world.grid[ny * world.W + nx] == 1:
				return true
	return false

# fill the corners the round light does not reach
func _frame(size, r):
	var box = Rect2(size / 2.0 - Vector2(r, r * 0.75) / 2.0, Vector2(r, r * 0.75))
	var dark = Color(0.01, 0.02, 0.06, 0.86)
	if box.position.y > 0:
		draw_rect(Rect2(0, 0, size.x, box.position.y), dark)
		draw_rect(Rect2(0, box.end.y, size.x, size.y - box.end.y), dark)

func _grass(p, c):
	var sway = sin(world.time * 1.7 + p.x * 0.05) * 2.0
	for i in [-4, 0, 4]:
		draw_line(p + Vector2(i, 0), p + Vector2(i * 1.4 + sway, -8 + abs(i)), c, 1.5)

func _water(s, x, y):
	var h = (x * 31 + y * 57) % 23
	var scene = world.area.get("scene", "")
	if scene in ["forest", "brick"]:  # dry ground: pebbles and tufts
		if h < 3: draw_circle(s + Vector2(h * 5 - 6, TH), 2.0, Color(0.6, 0.35, 0.25, 0.3))
		elif h == 7: _grass(s + Vector2(0, TH), Color(0.5, 0.4, 0.2, 0.4))
		return
	if scene == "hill":  # clouds drifting below
		if h < 3:
			var drift = sin(world.time * 0.4 + x * 0.7 + y) * 9.0
			for i in 3: draw_circle(s + Vector2(drift + i * 11 - 11, TH + (i % 2) * 4), 8.0, Color(0.75, 0.8, 0.9, 0.09))
		return
	if scene == "ash":  # embers rising from the dark
		if h < 3: draw_circle(s + Vector2(h * 7 - 7, TH - fposmod(world.time * 12 + x * 9, 26)), 1.6, Color(1.0, 0.5, 0.15, 0.7))
		return
	if scene == "cave" and h == 7:
		draw_circle(s + Vector2(0, TH), 2.5 + sin(world.time * 2 + x), Color(0.4, 0.95, 0.8, 0.5))
		return
	if h < 3:
		var w = sin(world.time * 1.3 + x + y) * 6.0
		draw_line(s + Vector2(-10 + w, TH), s + Vector2(10 + w, TH), Color(0.35, 0.6, 0.68, 0.22), 2.0)
	elif h == 7:
		var c = s + Vector2(0, TH + sin(world.time + x) * 1.5)
		draw_circle(c, 7, Color(0.16, 0.4, 0.24))
		draw_line(c, c + Vector2(8, -3), Color(0.035, 0.1, 0.13), 3)
		if (x + y) % 4 == 0: draw_circle(c + Vector2(-1, -3), 3.5, Color(0.95, 0.5, 0.65))

func _draw_lamp(at):
	var s = iso(at) + cam
	var flick = 1.0 + 0.12 * sin(world.time * 9 + at.x * 3) + 0.06 * sin(world.time * 23 + at.y)
	_disc(at, 1.3 * flick, Color(1.0, 0.6, 0.15, 0.09))
	_disc(at, 0.7 * flick, Color(1.0, 0.65, 0.2, 0.12))
	_poly(s, [Vector2(-7, -5), Vector2(7, -5), Vector2(3, 1), Vector2(-3, 1)], Color(0.62, 0.3, 0.16))
	_poly(s + Vector2(0, -6), [Vector2(-3, 0), Vector2(0, -10 * flick), Vector2(3, 0)], Color(1.0, 0.75, 0.25))

func _draw_fireflies(size):
	for i in 28:
		var t = world.time * 0.13 + i * 7.31
		var p = Vector2(fposmod(i * 211.0 + sin(t * 2.1) * 70 - world.local.pos.x * 20 + world.local.pos.y * 20, size.x), fposmod(i * 137.0 + cos(t * 1.7) * 55 - (world.local.pos.x + world.local.pos.y) * 10, size.y))
		var a = max(0.0, sin(world.time * 2.0 + i))
		draw_circle(p, 4.5, Color(0.8, 1.0, 0.4, 0.12 * a))
		draw_circle(p, 1.5, Color(0.9, 1.0, 0.55, 0.8 * a))

# walls are thick mangrove growth
func _draw_wall(t):
	var s = iso(t) + cam
	var c = world.area.wall
	# fade walls that would hide the hero
	var d = t + Vector2(0.5, 0.5) - world.local.pos
	var alpha = 0.35 if (d.x + d.y > 0 and d.x + d.y < 4.0 and abs(d.x - d.y) < 2.5) else 1.0
	var h = (int(t.x) * 41 + int(t.y) * 89) % 13
	var mid = s + Vector2(0, TH)
	# mud bank
	var l = s + Vector2(-TW, TH); var bot = s + Vector2(0, TH * 2); var r = s + Vector2(TW, TH)
	var mud = Color(0.2, 0.15, 0.11)
	var up = Vector2(0, -9)
	var scene = world.area.get("scene", "")
	if scene == "brick":  # broken walls of old estates
		var tall = Vector2(0, -20 - (h % 4) * 7)
		draw_colored_polygon(PackedVector2Array([l + tall, bot + tall, bot, l]), Color(c, alpha))
		draw_colored_polygon(PackedVector2Array([bot + tall, r + tall, r, bot]), Color(c.darkened(0.3), alpha))
		draw_colored_polygon(PackedVector2Array([s + tall, r + tall, bot + tall, l + tall]), Color(c.lightened(0.15), alpha))
		for i in range(1, 4):
			var step = tall * (i / 4.0)
			draw_polyline(PackedVector2Array([l + step, bot + step, r + step]), Color(0, 0, 0, 0.3 * alpha), 1.0)
		return
	if scene == "cave":  # wet stone teeth
		draw_colored_polygon(PackedVector2Array([s, r, bot, l]), Color(c.darkened(0.2), alpha))
		var tip = mid + Vector2((h % 5) * 3 - 6, -WALL_H - (h % 5) * 8)
		draw_colored_polygon(PackedVector2Array([l, tip, bot]), Color(c.lightened(0.08), alpha))
		draw_colored_polygon(PackedVector2Array([bot, tip, r]), Color(c.darkened(0.25), alpha))
		if h == 3: draw_circle(tip + Vector2(0, 10), 2.5, Color(0.4, 0.95, 0.8, alpha))
		return
	if scene == "hill":  # grey crags with green caps
		var high = Vector2(0, -16 - (h % 5) * 6)
		var peak = mid + high + Vector2((h % 7) * 3 - 9, -8)
		draw_colored_polygon(PackedVector2Array([l, peak, bot]), Color(c, alpha))
		draw_colored_polygon(PackedVector2Array([bot, peak, r]), Color(c.darkened(0.3), alpha))
		draw_colored_polygon(PackedVector2Array([l, s, peak]), Color(c.lightened(0.1), alpha))
		draw_colored_polygon(PackedVector2Array([s, r, peak]), Color(c.darkened(0.1), alpha))
		if h < 6: draw_circle(peak + Vector2(0, 3), 6, Color(0.25, 0.42, 0.24, alpha))
		return
	if scene == "ash":  # charred posts and dead branches
		draw_colored_polygon(PackedVector2Array([s, r, bot, l]), Color(c.lightened(0.05), alpha))
		var top_ = mid + Vector2((h % 5) * 3 - 6, -WALL_H - (h % 4) * 7)
		draw_line(mid, top_, Color(0.08, 0.06, 0.06, alpha), 7)
		draw_line(mid.lerp(top_, 0.6), mid.lerp(top_, 0.6) + Vector2(13 if h % 2 == 0 else -13, -10), Color(0.08, 0.06, 0.06, alpha), 4)
		if h % 4 == 0: draw_circle(mid.lerp(top_, 0.3), 3, Color(1.0, 0.45, 0.1, alpha * (0.5 + 0.4 * sin(world.time * 5 + h))))
		return
	if scene == "forest":  # tall sal trunks
		var crown = mid + Vector2((h % 5) * 3 - 6, -WALL_H * 1.3 - (h % 4) * 6)
		draw_line(mid, crown, Color(0.3, 0.2, 0.14, alpha), 7)
		draw_circle(crown + Vector2(-9, 4), 13, Color(c.darkened(0.1), alpha))
		draw_circle(crown + Vector2(9, 2), 14, Color(c, alpha))
		draw_circle(crown + Vector2(0, -8), 12, Color(c.lightened(0.12), alpha))
		return
	draw_colored_polygon(PackedVector2Array([l + up, bot + up, bot, l]), Color(mud, alpha))
	draw_colored_polygon(PackedVector2Array([bot + up, r + up, r, bot]), Color(mud.darkened(0.3), alpha))
	draw_colored_polygon(PackedVector2Array([s + up, r + up, bot + up, l + up]), Color(c.darkened(0.3), alpha))
	# roots and leaves
	var sway = sin(world.time * 1.1 + h) * 1.5
	var top = mid + Vector2((h % 5) * 3 - 6 + sway, -WALL_H - (h % 4) * 5)
	draw_line(mid + Vector2(-9, -4), top, Color(mud.lightened(0.15), alpha), 4)
	draw_line(mid + Vector2(10, -6), top, Color(mud.lightened(0.1), alpha), 3)
	draw_circle(top + Vector2(-13, 6), 15, Color(c.darkened(0.15), alpha))
	draw_circle(top + Vector2(14, 8), 13, Color(c.darkened(0.05), alpha))
	draw_circle(top + Vector2(0, -3), 17, Color(c.lightened(0.04), alpha))
	draw_circle(top + Vector2(-5, -10), 8, Color(c.lightened(0.16), alpha))

func _ellipse(p, radius, n = 28, from = 0.0, to = TAU):
	var pts = PackedVector2Array()
	for i in n + 1:
		var a = lerp(from, to, float(i) / n)
		pts.append(iso(p + Vector2(cos(a), sin(a)) * radius) + cam)
	return pts

func _disc(p, radius, color):
	var pts = _ellipse(p, max(0.05, radius))
	pts.resize(pts.size() - 1)
	draw_colored_polygon(pts, color)

func _draw_zone(z):
	if z.has("totem"): return
	var c = D.ELEMENT_COLORS[z.el]
	if z.hostile: c = c.lerp(Color(1, 0.1, 0.05), 0.55)
	if z.has("doom"):  # everything but the green circles
		var k = 1.0 - z.delay / z.total
		draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(c, 0.08 + 0.17 * k))
		for q in z.safe:
			_disc(q, World.SAFE_RADIUS, Color(0.2, 1.0, 0.45, 0.45))
			draw_polyline(_ellipse(q, World.SAFE_RADIUS), Color(0.6, 1.0, 0.7), 3.0)
			draw_polyline(_ellipse(q, World.SAFE_RADIUS * (2.0 - k)), Color(0.6, 1.0, 0.7, 0.5), 2.0)
		return
	if z.has("wave"):
		if z.delay > 0:
			draw_polyline(_ellipse(z.pos, 1.5, 40, z.gap + 0.55, z.gap + TAU - 0.55), c, 3.0)
		else:
			draw_polyline(_ellipse(z.pos, z.radius, 64, z.gap + 0.55, z.gap + TAU - 0.55), c, 9.0)
		return
	if z.delay > 0:  # telegraph: outline plus a disc that fills up
		var k = 1.0 - z.delay / max(0.01, z.total)
		_disc(z.pos, z.radius, Color(c, 0.14))
		_disc(z.pos, z.radius * k, Color(c, 0.28))
		draw_polyline(_ellipse(z.pos, z.radius), Color(c, 0.9), 2.0)
	elif z.has("trap"):
		var s = iso(z.pos) + cam
		draw_circle(s, 7, Color(0.25, 0.2, 0.15))
		draw_circle(s, 3, c)
	elif not z.has("blast"):
		_disc(z.pos, z.radius, Color(c, 0.2 + 0.06 * sin(world.time * 9)))
		draw_polyline(_ellipse(z.pos, z.radius), Color(c, 0.6), 2.0)
		for i in 7:
			var a = i * 2.4 + world.time
			var p = iso(z.pos + Vector2(cos(a), sin(a)) * z.radius * fmod(i * 0.37 + world.time * 0.6, 1.0)) + cam
			draw_line(p + Vector2(0, -16), p, c, 2.0)

func _draw_fx(f):
	var k = f.t / f.max
	var c = Color(f.color, k)
	match f.kind:
		"ring":
			draw_polyline(_ellipse(f.pos, f.radius * (1.1 - k * 0.7)), c, 5.0)
		"boom":
			_disc(f.pos, f.radius * (1.15 - k * 0.4), Color(f.color, k * 0.65))
		"arc":
			var a = f.dir.angle()
			var pts = _ellipse(f.pos, f.radius, 16, a - f.width / 2, a + f.width / 2)
			var poly = PackedVector2Array([iso(f.pos) + cam])
			poly.append_array(pts)
			draw_colored_polygon(poly, Color(f.color, k * 0.35))
			draw_polyline(pts, c, 4.0)
		"beam":
			var a = iso(f.a) + cam + Vector2(0, -22); var b = iso(f.b) + cam + Vector2(0, -22)
			var pts = PackedVector2Array([a])
			for i in range(1, 6):
				pts.append(a.lerp(b, i / 6.0) + Vector2(randf_range(-7, 7), randf_range(-7, 7)))
			pts.append(b)
			draw_polyline(pts, c, 4.0)
		"burst":
			var s = iso(f.pos) + cam + Vector2(0, -16)
			for i in 9:
				var a = i * TAU / 9 + float(f.seed % 100)
				draw_circle(s + Vector2(cos(a), sin(a) * 0.6) * (1.0 - k) * 38, 4.0 * k + 1, c)

func _shadow(p, r):
	_disc(p, r, Color(0, 0, 0, 0.35))

func _poly(s, pts, color):
	var out = PackedVector2Array()
	for p in pts: out.append(s + p)
	draw_colored_polygon(out, color)
	out.append(out[0])
	draw_polyline(out, Color(0.03, 0.02, 0.04, color.a * 0.85), 1.6)

func _humanoid(s, k, body, facing_x, weapon = "", head = Color(0.72, 0.52, 0.38), walk = 0.0, swing = 0.0):
	var stride = sin(walk) * 5.0
	draw_line(s + Vector2(-5, -10) * k, s + Vector2(-6 + stride, -max(0.0, stride) * 0.5) * k, body.darkened(0.45), 5 * k)
	draw_line(s + Vector2(5, -10) * k, s + Vector2(6 - stride, -max(0.0, -stride) * 0.5) * k, body.darkened(0.45), 5 * k)
	s += Vector2(0, -abs(cos(walk)) * 2.0 * k if walk != 0.0 else 0.0)
	_poly(s, [Vector2(-10, -10) * k, Vector2(10, -10) * k, Vector2(8, -30) * k, Vector2(-8, -30) * k], body)
	draw_circle(s + Vector2(0, -37) * k, 8.6 * k, Color(0.03, 0.02, 0.04, body.a * 0.85))
	draw_circle(s + Vector2(0, -37) * k, 7.5 * k, head)
	draw_arc(s + Vector2(0, -38) * k, 6.5 * k, PI, TAU, 10, Color(0.08, 0.05, 0.04, body.a), 3.5 * k)
	var f = 1.0 if facing_x >= 0 else -1.0
	var reach_out = sin(clamp(swing / 0.2, 0.0, 1.0) * PI)
	var hand = s + Vector2((12 + reach_out * 9) * f, -20 - reach_out * 4) * k
	draw_line(s + Vector2(6 * f, -27) * k, hand, body.lightened(0.15), 4 * k)
	var steel = Color(0.8, 0.82, 0.86); var wood = Color(0.45, 0.3, 0.18)
	match weapon:
		"sword", "dagger":
			var l = 22.0 if weapon == "sword" else 13.0
			draw_line(hand, hand + Vector2(7 * f, -l) * k, steel, 3 * k)
		"axe", "mace":
			var tip = hand + Vector2(7 * f, -20) * k
			draw_line(hand + Vector2(-2 * f, 5) * k, tip, wood, 3 * k)
			if weapon == "axe": _poly(tip, [Vector2(0, -4) * k, Vector2(10 * f, -1) * k, Vector2(8 * f, 9) * k, Vector2(0, 5) * k], steel)
			else: draw_circle(tip, 6 * k, steel.darkened(0.2))
		"spear", "staff":
			var tip = hand + Vector2(4 * f, -30) * k
			draw_line(hand + Vector2(-4 * f, 18) * k, tip, wood, 3 * k)
			draw_circle(tip, 4 * k, steel if weapon == "spear" else Color(0.5, 0.8, 1.0))
		"wand":
			draw_line(hand, hand + Vector2(9 * f, -11) * k, wood, 3 * k)
			draw_circle(hand + Vector2(9 * f, -11) * k, 3 * k, Color(1, 0.6, 0.2))
		"bow":
			draw_arc(hand + Vector2(-2 * f, 0), 14 * k, (-1.3 if f > 0 else PI - 1.3), (1.3 if f > 0 else PI + 1.3), 12, wood, 3 * k)
		"claw":
			for i in 3:
				draw_line(hand + Vector2(0, i * 3 - 3), hand + Vector2(9 * f, i * 3 - 8) * k, steel, 1.5 * k)

func _draw_hero(p):
	var s = iso(p.pos) + cam
	var c = D.CLASSES[p.hero.cls].color
	var mine = p == world.local
	_shadow(p.pos, 0.4)
	draw_polyline(_ellipse(p.pos, 0.5), Color(1, 1, 1, 0.55) if mine else Color(0.4, 1.0, 0.5, 0.7), 1.5)
	var f = iso(p.facing).x
	if p.down:
		_poly(s, [Vector2(-20, -10), Vector2(14, -10), Vector2(16, 0), Vector2(-18, 2)], c.darkened(0.35))
		draw_circle(s + Vector2(21, -6), 7, Color(0.6, 0.45, 0.35))
		if p.revive > 0: draw_arc(s + Vector2(0, -30), 12, -PI / 2, -PI / 2 + TAU * p.revive / 2.5, 24, Color(0.5, 1.0, 0.5), 4)
		_label(s + Vector2(0, -48), "DOWN - " + p.hero.char_name, Color(1, 0.4, 0.35), 14)
		return
	if p.dodge_t > 0.05:
		for i in 2:
			var back = s - iso(p.dodge_dir if mine else p.facing) * 0.45 * (i + 1)
			_humanoid(back, 1.0, Color(c, 0.3 - i * 0.1), f, "", Color(c, 0.3 - i * 0.1))
	var walk = world.time * 13.0 if p.moving else 0.0
	_humanoid(s, 1.1, c, f, p.hero.gear.weapon.type, Color(0.72, 0.52, 0.38), walk, p.swing)
	# a red gamchha sash flutters behind the hunter
	var back_x = -1.0 if f >= 0 else 1.0
	var flap = sin(world.time * 7.0 + p.id) * (4.0 if p.moving else 1.5)
	draw_polyline(PackedVector2Array([s + Vector2(0, -32), s + Vector2(11 * back_x, -28 + flap * 0.5), s + Vector2(21 * back_x, -22 + flap)]), Color(0.85, 0.2, 0.18), 4.0)
	if p.hero.gear.has("helm"):
		draw_arc(s + Vector2(0, -42), 9.5, PI, TAU, 10, Color(0.75, 0.6, 0.3), 4)
	for b in p.buffs:
		draw_polyline(_ellipse(p.pos, 0.65 + 0.05 * sin(world.time * 8)), Color(b.color, 0.8), 2.0)
	if not mine: _label(s + Vector2(0, -56), p.hero.char_name, Color(0.6, 1.0, 0.7), 13)

func _draw_enemy(e):
	var s = iso(e.pos) + cam
	_shadow(e.pos, e.r)
	var c = e.color
	if e.frozen > 0: c = c.lerp(Color(0.6, 0.85, 1.0), 0.65)
	if e.flash > 0: c = Color(1, 1, 1)
	var near = world.nearest_player(e.pos)
	var f = iso((near.pos if near != null else world.local.pos) - e.pos).x
	var k = e.r / 0.38
	var top = 48.0 * k
	if e.ail & 1: c = c.lerp(Color(1.0, 0.45, 0.1), 0.35)
	if e.ail & 2: c = c.lerp(Color(0.5, 0.9, 0.2), 0.35)
	if e.ail & 4: c = c.lerp(Color(0.55, 0.8, 1.0), 0.45)
	if e.ail & 8: draw_polyline(_ellipse(e.pos, e.r + 0.08, 9), Color(1, 0.95, 0.35, 0.8), 1.5)
	if e.ail & 1:
		for i in 3: draw_circle(s + Vector2(sin(world.time * 7 + i * 2) * 9, -18 - fmod(world.time * 40 + i * 11, 30)), 2.5, Color(1.0, 0.6, 0.15, 0.85))
	if e.rare: draw_polyline(_ellipse(e.pos, e.r + 0.15), Color(1, 0.85, 0.3), 2.0)
	if e.state in ["windup", "melee"]:
		draw_polyline(_ellipse(e.pos, e.r + 0.3), Color(1, 0.2, 0.15), 3.0)
		if e.state == "windup":
			draw_line(s, iso(e.pos + e.dir * 7.0) + cam, Color(1, 0.2, 0.15, 0.55), max(6.0, e.r * 40))
	if e.broken > 0.0:  # stars circle a staggered enemy
		draw_polyline(_ellipse(e.pos, e.r + 0.4), Color(1.0, 0.85, 0.3, 0.9), 3.0)
		for i in 3:
			var a = world.time * 5.0 + TAU * i / 3.0
			draw_circle(s + Vector2(cos(a) * 20, -top - 6 + sin(a) * 7), 3.5, Color(1.0, 0.9, 0.35))
	if e.beast:
		draw_polyline(_ellipse(e.pos, e.r + 0.28 + 0.05 * sin(world.time * 6)), Color(0.95, 0.3, 0.55), 2.5)
	if e.boss:
		if not Art.boss(self, e, s, c, f) and not Art2.boss(self, e, s, c, f): _draw_boss(e, s, c, f)
		return
	Art.monster(self, e, s, c, f, k)
	Art2.monster(self, e, s, c, f, k)
	match e.type:
		"wretch": _humanoid(s, k * 0.85, c, f, "", c.lightened(0.25), world.time * 9.0 + e.id if e.state == "chase" else 0.0)
		"crab":
			for i in [-1, 1]:
				for j in 3:
					draw_line(s + Vector2(8 * i, -8), s + Vector2((20 + j * 3) * i, -2 + j * 3), c.darkened(0.3), 3)
				draw_circle(s + Vector2(18 * i, -18), 6, c.lightened(0.1))
			_poly(s, [Vector2(-17, -8), Vector2(-9, -22), Vector2(9, -22), Vector2(17, -8), Vector2(0, -2)], c)
			draw_circle(s + Vector2(-4, -18), 2, Color.BLACK); draw_circle(s + Vector2(4, -18), 2, Color.BLACK)
		"spitter":
			draw_circle(s + Vector2(0, -13), 13, c)
			draw_circle(s + Vector2(0, -26), 8, c.lightened(0.1))
			draw_circle(s + Vector2(5 if f >= 0 else -5, -24), 4, Color(0.1, 0.2, 0))
		"hound":
			var d = 1.0 if f >= 0 else -1.0
			for x in [-11, -5, 6, 12]: draw_line(s + Vector2(x, -12), s + Vector2(x, 0), c.darkened(0.3), 3)
			_poly(s, [Vector2(-15, -20), Vector2(13, -22), Vector2(14, -10), Vector2(-13, -9)], c)
			draw_circle(s + Vector2(17 * d, -23), 7, c)
			draw_circle(s + Vector2(20 * d, -25), 2, Color(1, 0.2, 0.1))
		"bloat":
			var pulse = 1.0 + 0.07 * sin(world.time * 6 + e.pos.x)
			draw_circle(s + Vector2(0, -17), 16 * pulse, c)
			draw_circle(s + Vector2(-5, -21), 4, Color(1, 0.55, 0.2)); draw_circle(s + Vector2(6, -13), 3, Color(1, 0.55, 0.2))
			draw_circle(s + Vector2(0, -35), 7, c.lightened(0.15))
		"skeleton": _humanoid(s, k * 0.9, c, f, "bow", c.lightened(0.2))
		"brute":
			_humanoid(s, k * 0.95, c, f, "mace", c.lightened(0.15))
			for i in [-1, 1]: draw_circle(s + Vector2(11 * i, -30) * k * 0.95, 8, c.darkened(0.25))
		"acolyte":
			_poly(s, [Vector2(-12, 0), Vector2(12, 0), Vector2(5, -30), Vector2(-5, -30)], c)
			draw_circle(s + Vector2(0, -35), 8, c.darkened(0.35))
			draw_circle(s + Vector2(0, -35), 3, Color(0.6, 0.95, 1.0))
		"wisp":
			var bob = sin(world.time * 5 + e.pos.y) * 4
			draw_circle(s + Vector2(0, -26 + bob), 14, Color(c, 0.3))
			draw_circle(s + Vector2(0, -26 + bob), 7, c)
	if e.hp < e.max or e.rare:
		_bar(s + Vector2(0, -top - 6), 34.0, e.hp / e.max)
	if e.rare:
		_label(s + Vector2(0, -top - 12), e.name if e.beast else " ".join(e.mods) + " " + e.name, Color(1.0, 0.55, 0.7) if e.beast else Color(1, 0.88, 0.35), 14 if e.beast else 13)

func _bar(p, w, k):
	draw_rect(Rect2(p - Vector2(w / 2, 0), Vector2(w, 5)), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(p - Vector2(w / 2, 0), Vector2(w * clamp(k, 0.0, 1.0), 5)), Color(0.85, 0.15, 0.12))

func _draw_boss(e, s, c, f):
	var d = 1.0 if f >= 0 else -1.0
	var gold = Color(1.0, 0.82, 0.25)
	var ink = Color(0.03, 0.02, 0.04)
	var bone = Color(0.93, 0.9, 0.8)
	var red = Color(0.9, 0.15, 0.1)
	match e.type:
		"gorm":  # Mechho Bhoot: a lanky fish-hungry ghost with a fish on a line
			_humanoid(s, 2.1, c.darkened(0.3), f, "", Color(0.55, 0.68, 0.62), world.time * 6.0)
			for i in [-1, 1]: draw_circle(s + Vector2(6 * i, -80), 3.5, Color(1, 0.95, 0.5))
			var h = s + Vector2(34 * d, -52)
			draw_line(s + Vector2(22 * d, -38), h, Color(0.55, 0.68, 0.62), 6)
			var swing = sin(world.time * 4) * 7
			draw_line(h, h + Vector2(swing, 26), bone, 1.5)
			var fish = h + Vector2(swing, 34)
			_poly(fish, [Vector2(-13, 0), Vector2(0, -8), Vector2(13, 0), Vector2(0, 8)], Color(0.65, 0.75, 0.82))
			_poly(fish + Vector2(13, 0), [Vector2(0, 0), Vector2(9, -7), Vector2(9, 7)], Color(0.65, 0.75, 0.82))
			draw_circle(fish + Vector2(-6, -1), 1.8, ink)
		"leech":  # Petni: white sari, loose hair, hovering
			var p = s + Vector2(0, -14 + sin(world.time * 2.2) * 5)
			for i in 5:
				draw_line(p + Vector2(-10 + i * 5, -68), p + Vector2(-22 + i * 11 + sin(world.time * 3 + i) * 5, -8), ink, 6)
			_poly(p, [Vector2(-22, 4), Vector2(-8, -4), Vector2(0, 8), Vector2(10, -4), Vector2(22, 4), Vector2(9, -52), Vector2(-9, -52)], Color(0.9, 0.9, 0.86))
			draw_line(p + Vector2(-9, -50), p + Vector2(12, -6), red, 4)
			draw_circle(p + Vector2(0, -62), 11, Color(0.6, 0.68, 0.62))
			draw_arc(p + Vector2(0, -63), 11, PI, TAU, 14, ink, 8)
			for i in [-1, 1]:
				draw_circle(p + Vector2(4 * i, -62), 2.5, red)
				draw_line(p + Vector2(9 * i, -46), p + Vector2(28 * i, -30 + sin(world.time * 4 + i) * 6), Color(0.6, 0.68, 0.62), 4)
		"magistrate":  # Skondhokata: huge and headless, the eye is on its chest
			for i in [-1, 1]:
				draw_line(s + Vector2(10 * i, -26), s + Vector2(13 * i, 0), c.lightened(0.15), 11)
				draw_line(s + Vector2(20 * i, -62), s + Vector2(40 * i, -30 + sin(world.time * 3 + i) * 8), c.lightened(0.25), 10)
				draw_circle(s + Vector2(40 * i, -30 + sin(world.time * 3 + i) * 8), 8, c.lightened(0.25))
			_poly(s, [Vector2(-18, -22), Vector2(18, -22), Vector2(26, -70), Vector2(-26, -70)], c.lightened(0.2))
			_poly(s, [Vector2(-9, -70), Vector2(9, -70), Vector2(5, -77), Vector2(-5, -77)], Color(0.45, 0.06, 0.06))
			draw_circle(s + Vector2(0, -52), 10, Color(1, 0.9, 0.3))
			draw_circle(s + Vector2(3 * d, -52), 4.5, ink)
		"glutton":  # Khokkosh: round belly, horns, tusks
			draw_circle(s + Vector2(0, -34), 40, ink)
			draw_circle(s + Vector2(0, -34), 38, c)
			draw_circle(s + Vector2(0, -76), 18, c.lightened(0.1))
			for i in [-1, 1]:
				_poly(s + Vector2(12 * i, -88), [Vector2(-5, 4), Vector2(5, 4), Vector2(9 * i, -18)], bone)
				_poly(s + Vector2(8 * i, -68), [Vector2(-3, 0), Vector2(3, 0), Vector2(0, -10)], bone)
				draw_circle(s + Vector2(7 * i, -80), 3, red)
				draw_circle(s + Vector2(38 * i, -30 + sin(world.time * 5 + i) * 4), 12, c.darkened(0.2))
			draw_arc(s + Vector2(0, -34), 22, 0.35, PI - 0.35, 16, Color(0.3, 0.05, 0.05), 8)
		"osric":  # Brahmadaitya: very tall, white dhoti, sacred thread, wooden sandals
			for i in [-1, 1]:
				draw_line(s + Vector2(8 * i, -46), s + Vector2(11 * i, -4), Color(0.55, 0.42, 0.34), 7)
				draw_rect(Rect2(s + Vector2(11 * i - 9, -5), Vector2(18, 6)), Color(0.5, 0.3, 0.15))
			_poly(s, [Vector2(-15, -30), Vector2(15, -30), Vector2(11, -60), Vector2(-11, -60)], Color(0.92, 0.9, 0.84))
			_poly(s, [Vector2(-11, -58), Vector2(11, -58), Vector2(14, -100), Vector2(-14, -100)], Color(0.55, 0.42, 0.34))
			draw_line(s + Vector2(-11, -98), s + Vector2(10, -60), bone, 2.5)
			draw_circle(s + Vector2(0, -112), 12, Color(0.55, 0.42, 0.34))
			draw_line(s + Vector2(0, -124), s + Vector2(-9 * d, -132), ink, 4)
			for i in [-1, 1]:
				draw_circle(s + Vector2(4 * i, -114), 2.5, Color(1, 0.8, 0.3))
				draw_line(s + Vector2(13 * i, -96), s + Vector2(30 * i, -58), Color(0.55, 0.42, 0.34), 5)
			for i in 3:
				var a = world.time * 2 + i * TAU / 3
				draw_circle(s + Vector2(cos(a) * 40, -54 + sin(a) * 15), 6, Color(0.75, 0.55, 0.95))
		"thornmaw":  # Shakchunni: a spirit grown into a sheora tree, with her white bangles
			for i in 11:
				var a = PI + i * PI / 10.0 + sin(world.time * 2 + i) * 0.07
				var tip = s + Vector2(0, -42) + Vector2.from_angle(a) * 58
				draw_line(s + Vector2(0, -36), tip, Color(0.22, 0.16, 0.1), 5)
				draw_circle(tip, 9, c.darkened(0.05))
			_poly(s, [Vector2(-24, 0), Vector2(24, 0), Vector2(11, -54), Vector2(-11, -54)], Color(0.28, 0.2, 0.13))
			_poly(s, [Vector2(-13, -20), Vector2(13, -20), Vector2(9, -50), Vector2(-9, -50)], Color(0.85, 0.15, 0.15))
			draw_circle(s + Vector2(0, -62), 14, Color(0.55, 0.65, 0.5))
			draw_arc(s + Vector2(0, -64), 14, PI, TAU, 14, ink, 9)
			draw_line(s + Vector2(0, -76), s + Vector2(0, -68), red, 3)
			for i in [-1, 1]:
				draw_circle(s + Vector2(5 * i, -62), 3, Color(1, 0.95, 0.5))
				var hand = s + Vector2(34 * i, -24 + sin(world.time * 3 + i) * 7)
				draw_line(s + Vector2(10 * i, -46), hand, Color(0.55, 0.65, 0.5), 5)
				draw_arc(hand, 6, 0, TAU, 12, bone, 3)
		"vell":  # Nishi: a shadow that calls your name, carrying a lantern
			var p = s + Vector2(0, -10 + sin(world.time * 2.5) * 6)
			for i in 6:
				draw_circle(p + Vector2(sin(world.time * 2 + i) * 10, -6 - i * 10), 24 - i * 2.4, Color(0.06, 0.05, 0.13, 0.75))
			draw_circle(p + Vector2(0, -68), 12, Color(0.05, 0.04, 0.1))
			for i in [-1, 1]: draw_circle(p + Vector2(5 * i, -69), 3, Color(0.7, 0.95, 1.0))
			var lamp = p + Vector2(30 * d, -38)
			draw_line(p + Vector2(8 * d, -48), lamp, Color(0.06, 0.05, 0.13), 6)
			draw_circle(lamp + Vector2(0, 10), 18, Color(0.7, 0.9, 1.0, 0.18))
			draw_rect(Rect2(lamp + Vector2(-6, 2), Vector2(12, 16)), Color(0.75, 0.95, 1.0))
			draw_arc(p + Vector2(0, -68), 26, 0, TAU, 32, Color(0.6, 0.85, 1.0, 0.4 + 0.3 * sin(world.time * 5)), 2)
		"maelor":  # Nikumbha the Rakkhosh king
			_humanoid(s, 2.6, Color(0.45, 0.12, 0.16), f, "", c.lightened(0.25), world.time * 5.0)
			_crown(s + Vector2(0, -112), gold)
			for i in [-1, 1]:
				_poly(s + Vector2(17 * i, -102), [Vector2(-5, 4), Vector2(5, 4), Vector2(12 * i, -24)], bone)
				_poly(s + Vector2(7 * i, -89), [Vector2(-3, 0), Vector2(3, 0), Vector2(0, -12)], bone)
				draw_circle(s + Vector2(7 * i, -100), 3.5, Color(1, 0.8, 0.1))
				draw_arc(s + Vector2(24 * i, -62), 12, 0, TAU, 16, gold, 3)
			draw_arc(s + Vector2(0, -74), 18, 0.2, PI - 0.2, 14, gold, 4)
			var h = s + Vector2(38 * d, -50)
			draw_line(h + Vector2(0, 30), h + Vector2(8 * d, -40), Color(0.35, 0.2, 0.1), 8)
			draw_circle(h + Vector2(9 * d, -48), 15, Color(0.3, 0.3, 0.34))
			for i in 8: draw_line(h + Vector2(9 * d, -48), h + Vector2(9 * d, -48) + Vector2.from_angle(i * TAU / 8) * 22, gold.darkened(0.2), 3)

func _crown(p, color):
	_poly(p, [Vector2(-14, 8), Vector2(-16, -8), Vector2(-7, 0), Vector2(0, -12), Vector2(7, 0), Vector2(16, -8), Vector2(14, 8)], color)

func _draw_shot(s):
	var p = iso(s.pos) + cam + Vector2(0, -22)
	var c = D.ELEMENT_COLORS[s.el]
	var v = iso(s.vel).normalized()
	if s.hostile:
		draw_circle(p, s.r * 34 + 2, Color(1, 0.15, 0.1, 0.75))
		draw_circle(p, s.r * 22, c.lightened(0.3))
	elif s.el in ["phys", "light"]:
		draw_line(p - v * 18, p + v * 6, c, 3.0)
		draw_circle(p + v * 7, 2.5, Color.WHITE)
	else:
		draw_line(p - v * 16, p, Color(c, 0.45), s.r * 24)
		draw_circle(p, s.r * 22, c)

func _draw_drop(d):
	var s = iso(d.pos) + cam
	if d.has("gold"):
		for i in 3: draw_circle(s + Vector2(i * 5 - 5, -2 - (i % 2) * 3), 4, Color(1, 0.82, 0.2))
		return
	var item = d.item
	var bob = sin(world.time * 3 + d.id) * 2.0
	s += Vector2(0, bob)
	var c = Hero.RARITY_COLORS[item.rarity]
	if item.slot == "charm": c = Color(0.5, 1.0, 0.75)
	if item.rarity == 3: draw_line(s, s + Vector2(0, -90), Color(c, 0.5), 5)
	_poly(s, [Vector2(0, -14), Vector2(8, -7), Vector2(0, 0), Vector2(-8, -7)], c)
	_label(s + Vector2(0, -18), item.name, c, 13)

# "?" when something can be handed in here, "!" when there is work to take
func _quest_mark(w, n) -> String:
	var hero = w.local.hero
	var act = Hubs.act(w.area_id)
	var out = ""
	for q in Q.all():
		if q.act != act or q.giver != n.id: continue
		var st = Q.state(hero, q)
		if st == "ready": return "?"
		if st == "new": out = "!"
	return out

func _draw_npc(n):
	var s = iso(n[0]) + cam
	_shadow(n[0], 0.45)
	if n[1] == "Vendor":
		_humanoid(s, 1.2, n[2], 1, "")
		draw_rect(Rect2(s + Vector2(-30, -16), Vector2(18, 16)), Color(0.45, 0.3, 0.18))
	elif n[1] == "Smith":
		_humanoid(s, 1.3, n[2], 1, "mace")
		draw_rect(Rect2(s + Vector2(18, -14), Vector2(24, 8)), Color(0.3, 0.3, 0.33))  # anvil
		draw_rect(Rect2(s + Vector2(25, -7), Vector2(10, 9)), Color(0.22, 0.22, 0.25))
		for i in 3: draw_circle(s + Vector2(30 + sin(world.time * 9 + i * 2) * 7, -18 - fmod(world.time * 30 + i * 9, 20)), 1.8, Color(1.0, 0.65, 0.2))
	elif n[1] == "Hunt Drum":
		draw_rect(Rect2(s + Vector2(-17, -30), Vector2(34, 26)), n[2])
		draw_polyline(PackedVector2Array([s + Vector2(-17, -30), s + Vector2(-8, -5), s + Vector2(0, -30), s + Vector2(8, -5), s + Vector2(17, -30)]), Color(0.9, 0.8, 0.55), 1.5)
		draw_circle(s + Vector2(-17, -17), 13, Color(0.85, 0.74, 0.52))
		draw_circle(s + Vector2(-17, -17), 5, Color(0.25, 0.18, 0.14))
		draw_line(s + Vector2(8, -4), s + Vector2(14, 6), Color(0.45, 0.3, 0.18), 3.0)
		draw_line(s + Vector2(-8, -4), s + Vector2(-14, 6), Color(0.45, 0.3, 0.18), 3.0)
	else:
		for i in 3:
			draw_polyline(_ellipse(n[0], 0.4 + i * 0.25 + 0.06 * sin(world.time * 4 + i)), Color(n[2], 0.9 - i * 0.2), 3.0)
		_poly(s + Vector2(0, -34 + sin(world.time * 2) * 4), [Vector2(0, -18), Vector2(10, 0), Vector2(0, 18), Vector2(-10, 0)], n[2])
	_label(s + Vector2(0, -62), "Trader" if n[1] == "Vendor" else n[1], Color.WHITE)

func _draw_offering(l):
	var s = iso(l.pos) + cam
	if l.kind == "track":
		_draw_track(l, s)
		return
	_shadow(l.pos, 0.4)
	draw_rect(Rect2(s + Vector2(-9, -16), Vector2(18, 16)), Color(0.45, 0.4, 0.34))
	draw_rect(Rect2(s + Vector2(-13, -22), Vector2(26, 7)), Color(0.6, 0.45, 0.22))
	if l.used: return
	var flick = sin(world.time * 11) * 2.0
	_poly(s + Vector2(0, -32), [Vector2(0, -13 - flick), Vector2(6, 2), Vector2(0, 8), Vector2(-6, 2)], Color(1.0, 0.65, 0.2))
	draw_circle(s + Vector2(0, -28), 3, Color(1.0, 0.95, 0.6))
	draw_polyline(_ellipse(l.pos, 1.0 + 0.08 * sin(world.time * 3)), Color(1.0, 0.75, 0.3, 0.7), 2.0)
	_label(s + Vector2(0, -56), "Offering lamp", Color(1.0, 0.85, 0.5), 13)

# a paw print pressed into the ground, glowing until it is found
func _draw_track(l, s):
	var glow = Color(0.6, 0.85, 1.0) if not l.used else Color(0.35, 0.4, 0.45)
	draw_circle(s + Vector2(0, 0), 9, Color(glow, 0.85))
	for i in 4:
		draw_circle(s + Vector2(-13 + i * 8.7, -12 - (4 if i in [1, 2] else 0)), 3.8, Color(glow, 0.85))
	if l.used: return
	draw_polyline(_ellipse(l.pos, 1.3 + 0.15 * sin(world.time * 3)), Color(glow, 0.6), 2.0)
	_label(s + Vector2(0, -34), "Track", glow, 13)

func _draw_totem(z):
	var s = iso(z.pos) + cam
	var c = D.ELEMENT_COLORS[z.el]
	_shadow(z.pos, 0.35)
	if z.el == "chaos":
		_humanoid(s, 1.0, Color(c, 0.6), 1, "dagger", Color(c, 0.6))
	else:
		draw_rect(Rect2(s + Vector2(-7, -34), Vector2(14, 34)), Color(0.45, 0.3, 0.18))
		draw_circle(s + Vector2(0, -38), 9, c)
