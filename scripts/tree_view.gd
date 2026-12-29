extends Control
# The living tree: a banyan with three branches that leaf out as you feed it.

const B = preload("res://scripts/build.gd")

const U = preload("res://scripts/ui.gd")

const SIZE = Vector2(780, 400)
var menus

func _ready():
	custom_minimum_size = SIZE
	var h = menus.game.hero
	var tree = B.TREES[h.cls]
	for br in 3:
		for t in 5:
			var fruits = tree[br].tiers[t]
			for f in fruits.size():
				var at = _spot(br, t) + Vector2((f - (fruits.size() - 1) / 2.0) * 86, 0)
				_node(br, t, f, fruits[f], at)
		var l = Label.new()
		l.text = tree[br].name
		l.add_theme_color_override("font_color", B.ESSENCE_COLORS[B.ESSENCE[br]])
		l.add_theme_font_size_override("font_size", 15)
		l.add_theme_font_override("font", U.font("title"))
		l.position = Vector2(_spot(br, 0).x - 130, 374)
		l.size = Vector2(260, 24)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(l)

func _spot(br, t):
	return Vector2(130 + br * 260, 340 - t * 74)

func _node(br, t, f, node, at):
	var h = menus.game.hero
	var taken = h.tier_grown(br, t) and h.grown["%d_%d" % [br, t]] == f
	var color = B.ESSENCE_COLORS[B.ESSENCE[br]]
	var key = node[1].keys()[0]
	var tile = U.Tile.new()
	tile.tex = U.stat_icon(key)
	tile.round_ = true
	tile.size = Vector2(58, 58)
	tile.position = at - tile.size / 2
	var lines = menus._stat_lines(node[1])
	var foot = "Grown"
	if not taken:
		tile.disabled = not h.can_grow(br, t)
		foot = "Click to grow" if not tile.disabled else ("Other fruit chosen" if h.tier_grown(br, t) else "Needs %d %s essence" % [B.TIER_COST[t], B.ESSENCE_NAMES[B.ESSENCE[br]].to_lower()])
		if not h.tier_grown(br, t):
			tile.badge = str(B.TIER_COST[t])
			tile.badge_color = color
			if not tile.disabled: tile.edge = color
		tile.tint = U.INK
	else:
		tile.tint = Color.WHITE
		tile.fill = color.darkened(0.6)
		tile.edge = color
		tile.selected = true
	tile.set_card({"title": node[0], "color": color, "lines": lines, "foot": foot})
	tile.pressed.connect(func():
		if h.grow(br, t, f):
			menus.game.sfx.play("level")
			menus.game.gear_changed()
			menus.open_tree(), CONNECT_DEFERRED)
	add_child(tile)

func _draw():
	var h = menus.game.hero
	var wood = Color(0.34, 0.23, 0.14)
	var root = Vector2(SIZE.x / 2, SIZE.y - 24)
	draw_line(root, root - Vector2(0, 36), wood, 30)
	for br in 3:
		var from = root - Vector2(0, 30)
		for t in 5:
			var to = _spot(br, t)
			var alive = h.tier_grown(br, t)
			draw_line(from, to, wood.lightened(0.15) if alive else wood.darkened(0.35), 14 - t * 2)
			if alive:
				for i in 9:
					var p = from.lerp(to, 0.25 + i * 0.07) + Vector2(sin(i * 5.3 + t) * 22, cos(i * 3.1) * 10)
					draw_circle(p, 5, Color(0.2, 0.55, 0.28, 0.85))
			from = to
