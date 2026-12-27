extends Control
# The living tree: a banyan with three branches that leaf out as you feed it.

const B = preload("res://scripts/build.gd")

const SIZE = Vector2(960, 440)
var menus

func _ready():
	custom_minimum_size = SIZE
	var h = menus.game.hero
	var tree = B.TREES[h.cls]
	for br in 3:
		for t in 5:
			var fruits = tree[br].tiers[t]
			for f in fruits.size():
				var at = _spot(br, t) + Vector2((f - (fruits.size() - 1) / 2.0) * 146, 0)
				_node(br, t, f, fruits[f], at)
		var l = Label.new()
		l.text = tree[br].name
		l.add_theme_color_override("font_color", B.ESSENCE_COLORS[B.ESSENCE[br]])
		l.add_theme_font_size_override("font_size", 16)
		l.position = Vector2(_spot(br, 0).x - 150, 404)
		l.size = Vector2(300, 24)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(l)

func _spot(br, t):
	return Vector2(160 + br * 320, 375 - t * 82)

func _node(br, t, f, node, at):
	var h = menus.game.hero
	var taken = h.tier_grown(br, t) and h.grown["%d_%d" % [br, t]] == f
	var b = Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.size = Vector2(140, 40)
	b.position = at - b.size / 2
	b.add_theme_font_size_override("font_size", 13)
	b.text = node[0] if h.tier_grown(br, t) else "%s  (%d)" % [node[0], B.TIER_COST[t]]
	b.tooltip_text = node[0] + "\n" + "\n".join(B.stat_lines(node[1]))
	var color = B.ESSENCE_COLORS[B.ESSENCE[br]]
	if taken:
		var box = StyleBoxFlat.new()
		box.bg_color = color.darkened(0.6)
		box.border_color = color
		box.set_border_width_all(3)
		box.set_corner_radius_all(14)
		for s in ["normal", "hover", "pressed", "disabled"]: b.add_theme_stylebox_override(s, box)
		b.add_theme_color_override("font_disabled_color", Color.WHITE)
		b.disabled = true
	else:
		b.disabled = not h.can_grow(br, t)
	b.pressed.connect(func():
		if h.grow(br, t, f):
			menus.game.sfx.play("level")
			menus.game.gear_changed()
			menus.open_tree())
	add_child(b)

func _draw():
	var h = menus.game.hero
	var wood = Color(0.34, 0.23, 0.14)
	var root = Vector2(SIZE.x / 2, SIZE.y - 4)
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
					draw_circle(p, 6, Color(0.2, 0.55, 0.28, 0.85))
			from = to
