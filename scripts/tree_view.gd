extends Control
# The passive tree on screen. Drag to move, wheel to zoom; click a node to take
# it, right-click to refund it.

const P = preload("res://scripts/passives.gd")
const B = preload("res://scripts/build.gd")
const U = preload("res://scripts/ui.gd")

const SIZE = Vector2(940, 440)
const NODE_SIZE = {"start": 46.0, "small": 28.0, "notable": 40.0, "keystone": 50.0}
var menus
var tiles = {}
var dragging = false

func _ready():
	custom_minimum_size = SIZE
	clip_contents = true
	var h = menus.game.hero
	for id in P.nodes():
		var n = P.nodes()[id]
		var tile = U.Tile.new()
		tile.round_ = n.kind != "keystone"
		tile.mouse_filter = Control.MOUSE_FILTER_PASS
		var mine = id == P.start_of(h.cls)
		var taken = mine or id in h.passives
		var near = h.passive_near(id)
		tile.tex = U.icon("cl_" + n.cls) if n.kind == "start" else U.stat_icon(n.stats.keys()[0])
		var color = U.GOLD if n.kind != "keystone" else Color(1.0, 0.55, 0.35)
		tile.tint = Color.WHITE if taken else (U.INK if near else Color(0.5, 0.48, 0.45))
		tile.fill = color.darkened(0.55) if taken else U.SLOT
		tile.selected = taken
		tile.edge = U.GOOD if near and h.passive_points() > 0 else (color.darkened(0.4) if n.kind != "small" else U.GOLD_DIM)
		if n.kind == "start":
			tile.set_card({"title": D_name(n.cls) + " start", "color": U.GOLD, "lines": [], "foot": "Your path begins here" if mine else "Another class begins here"})
		else:
			var foot = "Click to take (1 point)"
			if taken: foot = "Right-click: refund for %d gold" % h.refund_cost() if h.can_refund(id) else "Refund the nodes beyond it first"
			elif not near: foot = "Not connected yet"
			elif h.passive_points() <= 0: foot = "No points: gain a level"
			tile.set_card({"title": n.name if n.name != "" else B.stat_lines(n.stats)[0] if not B.stat_lines(n.stats).is_empty() else menus._stat_lines(n.stats)[0][1],
				"color": color, "sub": "" if n.kind == "small" else n.kind.capitalize(), "lines": menus._stat_lines(n.stats), "foot": foot})
			tile.pressed.connect(func():
				if h.take_passive(id):
					menus.game.sfx.play("level")
					menus.game.gear_changed()
					menus.open_tree(), CONNECT_DEFERRED)
			tile.right_click = func():
				if h.refund_passive(id):
					menus.game.sfx.play("pickup")
					menus.game.gear_changed()
					menus.open_tree.call_deferred()
		add_child(tile)
		tiles[id] = tile
	if menus.tree_pan == null: center()
	place()

static func D_name(cls):
	return load("res://scripts/data.gd").CLASSES[cls].name

# look at your own corner of the tree
func center():
	menus.tree_zoom = 1.0
	menus.tree_pan = -P.nodes()[menus.game.hero.cls + ".p2"].pos

func spot(id) -> Vector2:
	return SIZE / 2 + (P.nodes()[id].pos + menus.tree_pan) * menus.tree_zoom

func place():
	var z = menus.tree_zoom
	for id in tiles:
		var t = tiles[id]
		var side = NODE_SIZE[P.nodes()[id].kind] * clampf(z, 0.55, 1.4)
		t.size = Vector2(side, side)
		t.position = spot(id) - t.size / 2
		t.visible = Rect2(Vector2.ZERO, SIZE).has_point(spot(id))
		t.queue_redraw()
	queue_redraw()

func zoom(by):
	menus.tree_zoom = clampf(menus.tree_zoom * by, 0.4, 1.5)
	place()

func _gui_input(ev):
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT: dragging = ev.pressed
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_UP: zoom(1.12)
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom(1.0 / 1.12)
		accept_event()
	elif ev is InputEventMouseMotion and dragging:
		menus.tree_pan = (menus.tree_pan + ev.relative / menus.tree_zoom).limit_length(600)
		place()

func _draw():
	var h = menus.game.hero
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.035, 0.03, 0.033))
	var mine = P.start_of(h.cls)
	var z = menus.tree_zoom
	for id in P.nodes():
		for other in P.nodes()[id].links:
			if other < id: continue
			var a = id == mine or id in h.passives
			var b = other == mine or other in h.passives
			draw_line(spot(id), spot(other), U.GOLD if a and b else (U.GOLD_DIM if a or b else Color(0.2, 0.18, 0.16)), (4.0 if a and b else 2.0) * z, true)
	for cls in P.ORDER:
		var at = SIZE / 2 + (P.nodes()[cls + ".start"].pos.normalized() * 610 + menus.tree_pan) * z
		var text = D_name(cls)
		var f = U.font("title")
		var fs = int(14 * clampf(z, 0.7, 1.2))
		draw_string(f, at - Vector2(f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2, -5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, U.GOLD if cls == h.cls else U.FAINT)
	draw_rect(Rect2(Vector2.ZERO, SIZE), U.GOLD_DIM, false, 1.0)
