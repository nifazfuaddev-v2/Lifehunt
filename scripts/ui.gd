extends RefCounted
# Shared look of the interface: colours, fonts, icons, tiles and tooltip cards.

const GOLD = Color(0.86, 0.69, 0.36)
const GOLD_DIM = Color(0.45, 0.36, 0.2)
const INK = Color(0.9, 0.87, 0.8)
const FAINT = Color(0.6, 0.57, 0.52)
const GOOD = Color(0.55, 0.9, 0.55)
const BAD = Color(1.0, 0.45, 0.38)
const PANEL = Color(0.055, 0.045, 0.045, 0.97)
const SLOT = Color(0.11, 0.095, 0.09, 0.96)

# stats that share an icon with another stat
const STAT_ICON = {"dmg_fire": "ignite", "dmg_light": "shock", "dmg_chaos": "res_chaos", "dmg_phys": "inc_dmg",
	"kill_heal": "kill", "elem_more": "inc_elem", "dmg_more": "dmg", "less_taken": "less", "far": "crit", "moving": "move",
	"low_life": "rage", "vs_full": "dmg", "vs_chilled": "chill", "boss_more": "kill", "deploy_dmg": "deploy",
	"extra_deploy": "deploy", "shatter": "chill", "spread": "poison", "storm": "shock", "aftershock": "explode",
	"proj_add": "pierce", "chain_add": "shock", "buff_power": "buff", "buff_dur": "dur", "freeze_chance": "chill",
	"cull": "kill", "dodge_cdr": "evade", "regen_pct": "regen", "life_pct": "life", "mana_pct": "mana", "armor_pct": "armor"}

static var _icons = {}
static var _fonts = {}
static var _theme

static func icon(key):
	if not _icons.has(key):
		var path = "res://art_ui/icons/%s.png" % key
		_icons[key] = load(path) if ResourceLoader.exists(path) else null
	return _icons[key]

static func stat_icon(key):
	var t = icon("a_" + STAT_ICON.get(key, key))
	return t if t != null else icon("m_star")

static func item_icon(item):
	if item.slot == "weapon": return icon("w_" + item.type)
	if item.slot == "charm": return icon("c_" + item.type)
	var t = icon("i_" + item.type)
	return t if t != null else icon("i_" + item.slot)

static func font(kind = "body"):
	if not _fonts.has(kind):
		var file = {"body": "alegreya-sans-latin-400-normal", "bold": "alegreya-sans-latin-700-normal",
			"title": "cinzel-latin-700-normal"}[kind]
		_fonts[kind] = load("res://art_ui/fonts/%s.ttf" % file)
	return _fonts[kind]

static func box(bg, border, width = 1, radius = 4, margin = 8):
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	return s

static func theme():
	if _theme != null: return _theme
	var t = Theme.new()
	t.default_font = font()
	t.default_font_size = 16
	t.set_stylebox("normal", "Button", box(SLOT, GOLD_DIM))
	t.set_stylebox("hover", "Button", box(Color(0.22, 0.17, 0.11), GOLD))
	t.set_stylebox("pressed", "Button", box(Color(0.32, 0.24, 0.13), GOLD))
	t.set_stylebox("disabled", "Button", box(Color(0.08, 0.075, 0.075), Color(0.22, 0.2, 0.18)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.43, 0.4))
	var panel = box(PANEL, GOLD_DIM, 2, 6, 18)
	panel.shadow_color = Color(0, 0, 0, 0.6)
	panel.shadow_size = 14
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "TooltipPanel", StyleBoxEmpty.new())
	t.set_stylebox("normal", "LineEdit", box(Color(0.03, 0.03, 0.03), GOLD_DIM))
	t.set_stylebox("focus", "LineEdit", box(Color(0, 0, 0, 0), GOLD))
	_theme = t
	return t

static func label(text, color = INK, fs = 16, kind = "body"):
	var l = Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", fs)
	if kind != "body": l.add_theme_font_override("font", font(kind))
	return l

static func picture(tex, size, color = INK):
	var r = TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(size, size)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.modulate = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

# an icon with a number or word beside it; hover for what it means
static func chip(tex, text, color = INK, tip = "", size = 22, fs = 17):
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	h.add_child(picture(tex, size, color))
	h.add_child(label(text, color, fs, "bold"))
	if tip != "":
		var over = Tile.new()
		over.flat_only = true
		over.set_card({"title": tip})
		var wrap = MarginContainer.new()
		wrap.add_child(h)
		wrap.add_child(over)
		return wrap
	return h

# the hover card. data: {title, color, sub, lines: [[icon, text, color]], foot, other: data}
static func card(data):
	var row = HBoxContainer.new()
	row.theme = theme()
	row.add_theme_constant_override("separation", 6)
	for d in [data, data.get("other")]:
		if d == null: continue
		var p = PanelContainer.new()
		p.add_theme_stylebox_override("panel", box(Color(0.03, 0.025, 0.028, 0.98), d.get("color", GOLD).darkened(0.25), 2, 5, 11))
		var v = VBoxContainer.new()
		v.add_theme_constant_override("separation", 3)
		p.add_child(v)
		if d.has("head"): v.add_child(label(d.head, FAINT, 12, "bold"))
		v.add_child(label(d.title, d.get("color", GOLD), 17, "title"))
		if d.get("sub", "") != "": v.add_child(label(d.sub, FAINT, 13))
		for line in d.get("lines", []):
			var h = HBoxContainer.new()
			h.add_theme_constant_override("separation", 7)
			if line[0] != null: h.add_child(picture(line[0], 17, line[2] if line.size() > 2 else GOLD))
			var l = label(line[1], line[2] if line.size() > 2 else INK, 15)
			if line[1].length() > 42:
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l.custom_minimum_size.x = 300
			h.add_child(l)
			v.add_child(h)
		if d.get("foot", "") != "": v.add_child(label(d.foot, FAINT, 13))
		row.add_child(p)
	return row

# A square button that is mostly a picture.
class Tile extends Button:
	var tex
	var tint = Color(0.9, 0.87, 0.8)
	var edge = Color(0.45, 0.36, 0.2)
	var fill = Color(0.11, 0.095, 0.09, 0.96)
	var caption = ""
	var badge = ""
	var badge_color = Color.WHITE
	var corner = null  # a small second icon, top left
	var corner_color = Color.WHITE
	var dots = []  # coloured gems along the top
	var selected = false
	var dim = false
	var round_ = false
	var flat_only = false  # invisible: only there for the hover card
	var data = {}
	var right_click: Callable

	func _init():
		focus_mode = Control.FOCUS_NONE
		for s in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func set_card(d):
		data = d
		tooltip_text = d.get("title", " ")

	func _make_custom_tooltip(_t):
		return load("res://scripts/ui.gd").card(data)

	func _gui_input(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT and right_click.is_valid():
			accept_event()
			right_click.call()

	func _draw():
		if flat_only: return
		var U = load("res://scripts/ui.gd")
		var cap_h = 0.0 if caption == "" else 20.0
		var side = min(size.x, size.y - cap_h)
		var r = Rect2((size.x - side) / 2, 0, side, side)
		var hover = is_hovered() and not disabled
		var bg = fill.lightened(0.09) if hover else fill
		var line = U.GOLD if selected or hover else edge
		var width = 3.0 if selected else 2.0
		if round_:
			draw_circle(r.get_center(), side / 2, bg)
			draw_arc(r.get_center(), side / 2 - 1, 0, TAU, 40, line, width, true)
		else:
			var s = U.box(bg, line, int(width), 6, 0)
			draw_style_box(s, r)
		if tex != null:
			var k = side * (0.64 if not round_ else 0.58)
			var c = tint
			if dim or disabled: c = Color(c.r * 0.4, c.g * 0.4, c.b * 0.4, 0.8)
			draw_texture_rect(tex, Rect2(r.get_center() - Vector2(k, k) / 2, Vector2(k, k)), false, c)
		if corner != null:
			draw_circle(r.position + Vector2(10, 10), 10, Color(0, 0, 0, 0.85))
			draw_texture_rect(corner, Rect2(r.position + Vector2(3, 3), Vector2(14, 14)), false, corner_color)
		for i in dots.size():
			draw_circle(r.position + Vector2(r.size.x - 9 - i * 12, 9), 4.5, dots[i])
		var f = U.font("bold")
		if badge != "":
			var w = f.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			var at = Vector2(r.end.x - w - 5, r.end.y - 5)
			draw_string_outline(f, at, badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color.BLACK)
			draw_string(f, at, badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, badge_color)
		if caption != "":
			var fs = 14
			while fs > 10 and f.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x: fs -= 1
			draw_string(f, Vector2(0, side + 15), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs,
				U.GOLD if selected or hover else (U.FAINT if dim or disabled else U.INK))
