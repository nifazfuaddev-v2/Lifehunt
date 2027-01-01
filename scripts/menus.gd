extends Control
# All menu screens. Each open_*() builds its screen from scratch.
# Rule of thumb: show a picture and a few words; the details live in hover cards.

const D = preload("res://scripts/data.gd")
const Hero = preload("res://scripts/hero.gd")
const B = preload("res://scripts/build.gd")
const TreeView = preload("res://scripts/tree_view.gd")
const C = preload("res://scripts/craft.gd")
const BAL = preload("res://scripts/balance.gd")
const H = preload("res://scripts/hunt.gd")
const Settings = preload("res://scripts/settings.gd")
const Hubs = preload("res://scripts/hubs.gd")
const Q = preload("res://scripts/quests.gd")
const U = preload("res://scripts/ui.gd")

const HERO_TABS = [["inventory", "m_bag", "Bag", "I"], ["hearts", "m_hearts", "Hearts", "H"], ["tree", "m_tree", "Tree", "P"], ["awaken", "m_awaken", "Awaken", "U"], ["skills", "m_skills", "Skills", "K"]]
const ROMAN = ["I", "II", "III", "IV", "V"]

var game
var current = ""
var confirm_delete = -1
var address = ""
var act_tab = -1
const Stash = preload("res://scripts/stash.gd")
var tree_pan = null  # where the passive tree is looked at
var tree_zoom = 1.0
var smith_tab = "relic"
var smith_slot = "weapon"
var heart_skill = 0
var pick_class = "reaver"
var pick_level = 0
var pick_name = ""

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = U.theme()
	visible = false

func close():
	current = ""
	visible = false
	for c in get_children():
		remove_child(c)
		c.queue_free()

# ---------- building blocks ----------
func _start(name, title, icon = "", dim = 0.6, closable = true):
	close()
	current = name
	visible = true
	var shade = ColorRect.new()
	shade.color = Color(0.015, 0.012, 0.018, dim)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel = PanelContainer.new()
	center.add_child(panel)
	var v = _col(panel, 12)
	var head = _row(v, 10)
	if icon != "": head.add_child(U.picture(U.icon(icon), 30, U.GOLD))
	head.add_child(U.label(title, U.GOLD, 26, "title"))
	if closable:
		var gap = Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gap.custom_minimum_size.x = 30
		head.add_child(gap)
		var x = _tile(head, "m_close", "", close, 30)
		x.set_card({"title": "Close  (Esc)"})
		head.alignment = BoxContainer.ALIGNMENT_BEGIN
	var line = ColorRect.new()
	line.color = U.GOLD_DIM
	line.custom_minimum_size.y = 1
	v.add_child(line)
	return v

func _col(parent, gap = 8):
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	parent.add_child(v)
	return v

func _row(parent, gap = 8):
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(h)
	return h

func _grid(parent, columns, gap = 6):
	var g = GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", gap)
	g.add_theme_constant_override("v_separation", gap)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(g)
	return g

func _text(parent, text, color = U.INK, fs = 16, kind = "body", width = 0):
	var l = U.label(text, color, fs, kind)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if width > 0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = width
	parent.add_child(l)
	return l

# size is the square; a caption adds 20 pixels below it
func _tile(parent, icon, caption, action, size = 64, width = 0):
	var t = U.Tile.new()
	t.tex = U.icon(icon) if icon is String else icon
	t.caption = caption
	t.custom_minimum_size = Vector2(max(size, width), size + (0 if caption == "" else 20))
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	t.pressed.connect(func(): game.sfx.play("pickup"))
	if action != null: t.pressed.connect(action, CONNECT_DEFERRED)
	parent.add_child(t)
	return t

# a wide button: icon plus one or two words
func _button(parent, icon, text, action, width = 200):
	var b = Button.new()
	b.text = "  " + text
	b.custom_minimum_size = Vector2(width, 40)
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if icon != "":
		b.icon = U.icon(icon)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 22)
		b.add_theme_color_override("icon_normal_color", U.GOLD)
		b.add_theme_color_override("icon_disabled_color", U.GOLD_DIM)
	b.pressed.connect(action, CONNECT_DEFERRED)
	parent.add_child(b)
	return b

func _scroll(parent, size):
	var sc = ScrollContainer.new()
	sc.custom_minimum_size = size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)
	var v = _col(sc, 6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v

# the four character screens share a row of tabs
func _hero_window(name, title, icon):
	if name != "tree": tree_pan = null
	var v = _start(name, title, icon)
	var tabs = _row(v, 6)
	for t in HERO_TABS:
		var tile = _tile(tabs, t[1], t[2], Callable(self, "open_" + t[0]), 40, 76)
		tile.selected = t[0] == name
		tile.set_card({"title": "%s  (%s)" % [t[2], t[3]]})
	return v

# ---------- cards ----------
func _item_lines(item):
	var lines = []
	var temper = int(item.get("temper", 0))
	if temper > 0: lines.append([U.icon("m_temper"), "Tempered +%d" % temper, U.GOLD])
	if item.slot == "charm":
		lines.append([U.icon("c_" + item.type), D.CHARMS[item.type].text])
		return lines
	if item.slot == "weapon":
		var dmg = Hero.damage_of(item)
		lines.append([U.icon("m_attack"), "%d - %d damage" % dmg])
		lines.append([U.icon("a_speed"), "%.2f per second" % item.aps])
	var stats = Hero.stats_of(item)
	for k in stats:
		var text = Hero.stat_text(k, stats[k])
		if text != "":
			lines.append([U.stat_icon(k), text, Color(0.6, 0.85, 1.0) if item.get("imbue", "") == k else U.INK])
	return lines

func _item_card(item, compare = false, foot = ""):
	var data = {"title": item.name, "color": Hero.RARITY_COLORS[item.rarity],
		"sub": "%s  %s  -  level %d" % [Hero.RARITY_NAMES[item.rarity], item.type.capitalize(), item.ilvl],
		"lines": _item_lines(item), "foot": foot}
	if item.has("flavor"): data.lines.append([null, "\"%s\"" % item.flavor, U.FAINT])
	if compare:
		var s = game.hero.slot_for(item)
		if game.hero.gear.has(s):
			data.other = _item_card(game.hero.gear[s])
			data.other.head = "WORN NOW"
	return data

func _item_tile(parent, item, action, size = 54):
	var t = _tile(parent, U.item_icon(item), "", action, size)
	var c = Hero.RARITY_COLORS[item.rarity]
	t.tint = c
	t.edge = c.darkened(0.45) if item.rarity > 0 else U.GOLD_DIM
	t.fill = Color(0.11, 0.095, 0.09).lerp(c, 0.08 if item.rarity > 0 else 0.0)
	if item.get("temper", 0) > 0: t.badge = "+%d" % item.temper
	return t

func _skill_card(id, sub = "", foot = ""):
	var s = D.SKILLS[id]
	var lines = [[null, s.desc], [U.icon("a_mana"), "%d mana" % s.cost], [U.icon("a_cdr"), "%.1f s cooldown" % s.cd]]
	if s.has("mult"): lines.append([U.icon("m_attack"), "%d%% weapon damage%s" % [round(s.mult * 100), " per hit" if s.has("tick") or s.has("count") else ""]])
	return {"title": s.name, "color": D.ELEMENT_COLORS[s.el], "sub": sub, "lines": lines, "foot": foot}

func _stat_lines(stats):
	var lines = []
	for k in stats:
		var text = B.stat_lines({k: stats[k]})
		if not text.is_empty(): lines.append([U.stat_icon(k), text[0]])
		elif D.AFFIXES.has(k): lines.append([U.stat_icon(k), D.AFFIXES[k][0] % stats[k]])
	return lines

# ---------- title and new hunter ----------
func open_title(note = ""):
	var v = _start("title", "LIFEHUNT", "m_skull", 0.93, false)
	v.get_child(0).get_child(1).add_theme_font_size_override("font_size", 56)
	if note != "": _text(v, note, U.BAD, 15, "body", 520)
	var slots = _row(v, 16)
	for i in 3:
		var col = _col(slots, 6)
		var d = Hero.peek(i)
		if d == null:
			var t = _tile(col, "m_person", "New hunter", open_create.bind(i), 150, 170)
			t.tint = U.GOLD_DIM
		else:
			var c = D.CLASSES[d.cls]
			var t = _tile(col, "cl_" + d.cls, d.char_name, game.continue_slot.bind(i), 150, 170)
			t.tint = c.color.lightened(0.35)
			t.badge = "Lv %d" % d.level
			t.set_card({"title": d.char_name, "sub": "Level %d %s" % [d.level, c.name], "foot": "Click to continue"})
			var del = _button(col, "m_trash", "Sure?" if confirm_delete == i else "Delete", _delete.bind(i), 120)
			if confirm_delete == i: del.add_theme_color_override("font_color", U.BAD)
	var row = _row(v, 16)
	_tile(row, "m_party", "Co-op", open_coop, 52, 80)
	_settings_tiles(row, open_title)
	_tile(row, "m_exit", "Quit", func(): get_tree().quit(), 52, 80)

func _delete(i):
	if confirm_delete == i:
		DirAccess.remove_absolute(Hero.path(i))
		confirm_delete = -1
	else:
		confirm_delete = i
	open_title()

func open_create(slot):
	var v = _start("create", "New hunter", "m_person", 0.93, false)
	var classes = _row(v, 10)
	for id in D.CLASSES:
		var c = D.CLASSES[id]
		var t = _tile(classes, "cl_" + id, c.name, func():
			pick_class = id
			open_create(slot), 84, 100)
		t.selected = id == pick_class
		t.tint = c.color.lightened(0.35)
	var c = D.CLASSES[pick_class]
	_text(v, c.desc, U.INK, 18)
	var mid = _row(v, 40)
	var stats = _col(mid, 6)
	for s in [["a_str", c.str, "Strength"], ["a_dex", c.dex, "Dexterity"], ["a_int", c.int, "Intelligence"], ["a_life", c.life, "Life"], ["a_mana", c.mana, "Mana"]]:
		stats.add_child(U.chip(U.icon(s[0]), str(s[1]), U.INK, s[2]))
	var right = _col(mid, 8)
	var skills = _row(right, 8)
	for i in 4:
		var s = D.SKILLS[c.skills[i]]
		var t = _tile(skills, "s_" + c.skills[i], s.name, null, 64, 110)
		t.tint = D.ELEMENT_COLORS[s.el]
		t.set_card(_skill_card(c.skills[i], "Starting skill" if i < 2 else "Learn with a Skill Gem"))
	var paths = _row(right, 18)
	for name in B.AWAKENINGS:
		var a = B.AWAKENINGS[name]
		if a.cls != pick_class: continue
		var chip = U.chip(U.icon("m_awaken"), name, U.FAINT, "%s: %s" % [name, ", ".join(a.nodes.map(func(n): return n[0]))], 18, 15)
		paths.add_child(chip)
	var bottom = _row(v, 12)
	var name_edit = LineEdit.new()
	name_edit.placeholder_text = "Name (optional)"
	name_edit.text = pick_name
	name_edit.max_length = 16
	name_edit.custom_minimum_size.x = 200
	name_edit.text_changed.connect(func(t): pick_name = t)
	bottom.add_child(name_edit)
	var start = OptionButton.new()
	for option in [["Normal start", 0], ["Test hunter: level 24", 24], ["Test hunter: level 38", 38], ["Test hunter: level 50", 50]]:
		start.add_item(option[0])
		start.set_item_metadata(start.item_count - 1, option[1])
		if option[1] == pick_level: start.select(start.item_count - 1)
	start.tooltip_text = "Test hunters start with every Heart, waypoint, skill and gear"
	start.focus_mode = Control.FOCUS_NONE
	start.item_selected.connect(func(i): pick_level = start.get_item_metadata(i))
	bottom.add_child(start)
	_button(bottom, "m_back", "Back", open_title, 110).icon = null
	_button(bottom, "m_attack", "Begin", func(): game.new_character(pick_class, pick_name.strip_edges(), slot, pick_level), 160)

# ---------- co-op ----------
func open_coop(note = ""):
	var v = _start("coop", "Co-op", "m_party", 0.93, false)
	if note != "": _text(v, note, U.BAD, 15, "body", 460)
	var steps = _row(v, 26)
	for s in [["m_party", "1. Same Radmin network"], ["m_host", "2. One hosts"], ["m_join", "3. Others join"]]:
		var col = _col(steps, 4)
		col.add_child(U.picture(U.icon(s[0]), 40, U.GOLD))
		_text(col, s[1], U.INK, 15)
	_text(v, "First time hosting: allow Lifehunt through the Windows firewall.", U.FAINT, 14)
	var edit = LineEdit.new()
	edit.placeholder_text = "Host's address, e.g. 26.12.34.56 (to join)"
	edit.text = address
	edit.custom_minimum_size.x = 340
	edit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	edit.text_changed.connect(func(t): address = t)
	v.add_child(edit)
	var any = false
	for i in 3:
		var d = Hero.peek(i)
		if d == null: continue
		any = true
		var row = _row(v)
		row.add_child(U.picture(U.icon("cl_" + d.cls), 28, D.CLASSES[d.cls].color.lightened(0.35)))
		var l = U.label("%s  -  %d" % [d.char_name, d.level])
		l.custom_minimum_size.x = 170
		row.add_child(l)
		_button(row, "m_host", "Host", game.host_slot.bind(i), 100)
		_button(row, "m_join", "Join", func():
			if address.strip_edges() == "": open_coop("Type the host's address first.")
			else: game.join_game(i, address), 100)
	if not any: _text(v, "Make a hunter first.", U.GOLD)
	_button(v, "", "Back", open_title, 180)

func open_connecting(to):
	var v = _start("connecting", "Joining...", "m_join", 0.95, false)
	_text(v, to, U.INK, 20)
	_button(v, "m_close", "Cancel", game.to_title, 220)

func open_party():
	var v = _start("party", "Game open", "m_party")
	var list = game.net.addresses()
	var radmin = list.any(func(a): return "Radmin" in a)
	_text(v, "Friends join with:" if not list.is_empty() else "No network address found.", U.FAINT)
	for a in list:
		_text(v, a, U.GOOD, 24, "bold")
	if not radmin: _text(v, "Start Radmin VPN so friends elsewhere can reach you.", U.GOLD, 15, "body", 420)
	var row = _row(v, 4)
	for i in game.net.MAX_PLAYERS:
		row.add_child(U.picture(U.icon("m_person"), 34, U.GOOD if i <= game.guests.size() else Color(0.25, 0.23, 0.2)))
	_button(v, "m_attack", "Play", close, 260)

# ---------- pause and settings ----------
func open_pause():
	var v = _start("pause", "Menu" if game.net.active() else "Paused", "m_menu")
	var main = _row(v, 10)
	_tile(main, "m_play", "Resume", close, 62, 88)
	for t in HERO_TABS:
		_tile(main, t[1], t[2], Callable(self, "open_" + t[0]), 62, 88)
	if not game.is_client():
		_tile(main, "m_party", "Invite" if game.net.active() else "Open co-op", func():
			if game.open_to_friends(): open_party(), 62, 88)
	var keys = _grid(v, 4, 18)
	for k in [["m_mouse", "Aim / attack", "Mouse"], ["m_sprint", "Sprint", "Shift"], ["m_dodge", "Dodge", "Space"], ["m_potion", "Flasks", "1  2"],
			["m_map", "Move", "WASD"], ["m_star", "Skills", "RMB Q E R"], ["m_portal", "Hub", "T"], ["m_full", "Fullscreen", "F11"]]:
		var h = _row(keys, 6)
		h.alignment = BoxContainer.ALIGNMENT_BEGIN
		h.add_child(U.picture(U.icon(k[0]), 24, U.GOLD))
		var col = _col(h, -2)
		col.add_child(U.label(k[2], U.INK, 15, "bold"))
		col.add_child(U.label(k[1], U.FAINT, 13))
	var row = _row(v, 10)
	_settings_tiles(row, open_pause)
	_tile(row, "m_exit", "Leave" if game.net.active() else "Save & quit", func(): game.to_title(), 52, 80)

func _settings_tiles(parent, again):
	var level = game.music.level
	var m = _tile(parent, "m_music", "Music " + ("off" if level == 0 else "%d%%" % (level * 25)), func():
		game.music.set_level((game.music.level + 1) % 5)
		Settings.save_from(game)
		again.call(), 52, 80)
	m.dim = level == 0
	var fx = game.sfx.level
	var s = _tile(parent, "m_sound", "Sound " + ("off" if fx == 0 else "%d%%" % (fx * 25)), func():
		game.sfx.set_level((game.sfx.level + 1) % 5)
		Settings.save_from(game)
		again.call(), 52, 80)
	s.dim = game.sfx.muted
	_tile(parent, "m_gfx", ["Low", "Medium", "High"][game.view.three.quality] + " gfx", func():
		game.view.three.apply_quality((game.view.three.quality + 1) % 3)
		Settings.save_from(game)
		again.call(), 52, 80)
	var f = _tile(parent, "m_fps", "FPS " + ("on" if game.hud.show_fps else "off"), func():
		game.hud.show_fps = not game.hud.show_fps
		Settings.save_from(game)
		again.call(), 52, 80)
	f.dim = not game.hud.show_fps

# ---------- the Hunt ----------
func open_hunt(want = 0):
	var v = _start("hunt", "The Hunt", "m_drum")
	var h = game.hero
	var offers = game.hunt_offers(want)
	var night = game.night
	var top = mini(h.hunt_best + 1, H.MAX_NIGHT)
	var info = _row(v, 26)
	info.add_child(U.chip(U.icon("m_skull"), str(h.hunt_kills), U.INK, "Quarries taken"))
	info.add_child(U.chip(U.icon("m_star"), str(h.hunt_best), U.GOLD, "Deepest night"))
	info.add_child(U.chip(U.icon("p_moon"), str(h.parts.get("moon", 0)), Color(0.75, 0.9, 1.0), "Moonsilver: tempers gear past +5"))
	var pick = _row(v, 10)
	_button(pick, "", "<", open_hunt.bind(night - 1), 50).disabled = night <= 1
	var l = _text(pick, "Night %d" % night, Color(0.75, 0.9, 1.0), 24, "title")
	l.custom_minimum_size.x = 200
	_button(pick, "", ">", open_hunt.bind(night + 1), 50).disabled = night >= top
	_text(v, "Monster level %d" % H.level_of(night), U.FAINT, 14)
	var row = _row(v, 14)
	for c in offers:
		var frame = PanelContainer.new()
		frame.add_theme_stylebox_override("panel", U.box(U.SLOT, U.GOLD_DIM, 1, 6, 10))
		row.add_child(frame)
		var col = _col(frame, 8)
		col.custom_minimum_size.x = 270
		var boss = D.BOSSES[c.boss]
		_text(col, boss.name, Color(1.0, 0.75, 0.4), 16, "title", 270).custom_minimum_size.y = 44
		_text(col, D.AREAS[H.home_of(c.boss)].name, U.FAINT, 14)
		var omens = _row(col, 6)
		omens.custom_minimum_size.y = 50
		for o in c.omens:
			var t = _tile(omens, "m_skull", "", null, 44)
			t.tint = U.BAD
			t.set_card({"title": H.OMENS[o].name, "color": U.BAD, "lines": [[null, H.OMENS[o].text]]})
		var pay = _row(col, 14)
		pay.add_child(U.chip(U.icon("p_moon"), "%d / %d" % [H.moonsilver(c, false), H.moonsilver(c, true)], Color(0.75, 0.9, 1.0), "Moonsilver (more if you finish before moonset)"))
		pay.add_child(U.chip(U.icon("m_relic"), "", U.GOLD, "Trophy: " + C.TROPHIES[c.boss]))
		_button(col, "m_hunt", "Hunt", game.start_hunt.bind(c), 260)
	_text(v, "Follow three tracks to find your quarry.", U.FAINT, 14)

func open_ending():
	var v = _start("ending", "The First Hunter Falls", "m_crown", 0.85, false)
	_text(v, "Before there were kings or villages he hunted these lands, and every monster you met was something he left alive.\nNow the drum in every camp is yours.", U.INK, 17, "body", 520)
	_text(v, "THE HUNT IS OPEN", Color(0.75, 0.9, 1.0), 24, "title")
	_button(v, "m_play", "Continue", close, 260)

func open_dead():
	var v = _start("dead", "You have fallen", "m_skull", 0.6, false)
	var row = _row(v, 20)
	row.add_child(U.chip(U.icon("m_coins"), "-10%", U.BAD, "Gold lost. You keep your gear."))
	if game.is_client():
		_text(v, "Waiting for the host...", U.FAINT)
		_button(v, "m_exit", "Leave", func(): game.to_title(), 220)
	else:
		if not game.world.is_town and game.world.contract.is_empty():
			_button(v, "m_checkpoint", "Rise at the last checkpoint", game.rise_at_checkpoint, 280)
		_button(v, "m_host", "Return to " + Hubs.NAMES[Hubs.act(game.hub_for(game.world.area_id))], game.respawn, 280)

# ---------- the map of this area ----------
const MapView = preload("res://scripts/mapview.gd")

func open_map():
	var w = game.world
	if w == null or w.is_town: return
	var v = _start("map", w.area.name, "m_map")
	var here = w.point_near(w.local)
	var view = MapView.new()
	view.setup(w, 3.3 * minf(1.0, 120.0 / w.W))
	v.add_child(view)
	for i in w.props.size():
		var l = w.props[i]
		if not l.kind in ["waypoint", "checkpoint"] or not l.used: continue
		var t = U.Tile.new()
		t.tex = U.icon("m_waypoint" if l.kind == "waypoint" else "m_checkpoint")
		t.tint = Color(0.55, 0.85, 1.0)
		t.size = Vector2(34, 34)
		t.position = view.spot(l.pos) - t.size / 2
		t.disabled = here < 0 or i == here
		t.selected = i == here
		t.set_card({"title": "Waypoint (entrance)" if l.kind == "waypoint" else "Checkpoint %d" % _point_number(w, i),
			"sub": "You are here" if i == here else ("Click to travel" if here >= 0 else "Stand at a waypoint or checkpoint to travel")})
		t.pressed.connect(game.warp_to.bind(i), CONNECT_DEFERRED)
		view.add_child(t)
	var lit = w.props.filter(func(l): return l.kind == "checkpoint" and l.used).size()
	var all = w.props.filter(func(l): return l.kind == "checkpoint").size()
	_text(v, "Checkpoints %d / %d.  %s" % [lit, all, "Click one to travel there." if here >= 0 else "Stand at one to travel."], U.FAINT, 14)
	if here >= 0 and w.props[here].kind == "waypoint" and not game.is_client() and w.contract.is_empty():
		_button(v, "m_waypoint", "Other areas", open_waypoint, 220)

func _point_number(w, index):
	var n = 0
	for i in index + 1:
		if w.props[i].kind == "checkpoint": n += 1
	return n

# ---------- hearts ----------
func open_hearts():
	var v = _hero_window("hearts", "Hearts", "m_hearts")
	var h = game.hero
	var owned = h.owned_hearts()
	var skills = h.slots
	var top = _row(v, 16)
	for i in 4:
		var filled = skills[i] != ""
		var s = D.SKILLS[skills[i]] if filled else {"name": "Empty", "el": "phys"}
		var t = _tile(top, "s_" + skills[i] if filled else "m_skills", s.name, func():
			heart_skill = i
			open_hearts(), 68, 120)
		t.tint = D.ELEMENT_COLORS[s.el]
		t.selected = i == heart_skill
		t.dim = not h.skill_unlocked(i)
		t.dots = h.hearts_in(i).map(func(id): return B.HEARTS[id].color)
		var card = _skill_card(skills[i]) if filled else {"title": "Empty slot", "lines": []}
		for id in h.hearts_in(i):
			card.lines.append([U.icon("m_hearts"), B.HEARTS[id].name, B.HEARTS[id].color])
		t.set_card(card)
	var fitted = h.hearts_in(heart_skill)
	var sockets = _row(v, 10)
	for j in 2:
		if j < fitted.size():
			var id = fitted[j]
			var t = _tile(sockets, "m_hearts", B.HEARTS[id].name, func():
				h.set_heart(heart_skill, id)
				game.gear_changed()
				open_hearts(), 52, 130)
			t.round_ = true
			t.tint = B.HEARTS[id].color
			t.set_card({"title": B.HEARTS[id].name, "color": B.HEARTS[id].color, "lines": [[null, B.HEARTS[id].text]], "foot": "Click to take out"})
		else:
			var locked = j >= h.heart_slots()
			var t = _tile(sockets, "m_lock" if locked else "m_hearts", "Level 12" if locked else "Empty", null, 52, 130)
			t.round_ = true
			t.dim = true
			t.tint = U.GOLD_DIM
	var box = _scroll(v, Vector2(660, 250))
	if owned.is_empty(): _text(box, "Slay a boss to claim its Heart.", U.GOLD)
	var grid = _grid(box, 9, 8)
	for id in B.HEARTS:
		var heart = B.HEARTS[id]
		if not id in owned:
			var q = _tile(grid, "m_lock", "", null, 62)
			q.dim = true
			q.round_ = true
			q.set_card({"title": "Unclaimed Heart", "sub": "Taken from a boss"})
			continue
		var used = -1
		for i in 4:
			if id in h.hearts_in(i): used = i
		var t = _tile(grid, "m_hearts", "", func():
			h.set_heart(heart_skill, id)
			game.gear_changed()
			open_hearts(), 62)
		t.round_ = true
		t.tint = heart.color
		if used >= 0:
			t.corner = U.icon("s_" + skills[used] if skills[used] != "" else "m_skills")
			t.selected = used == heart_skill
		t.set_card({"title": heart.name, "color": heart.color, "lines": [[null, heart.text]],
			"foot": "Click to take out" if used == heart_skill else ("Click to move here" if used >= 0 else "Click to fit")})
	_text(v, "Pick a skill, then click a Heart.", U.FAINT, 14)

# ---------- skills ----------
const SLOT_KEYS = ["RMB", "Q", "E", "R"]
var skill_slot = 0
var skill_tab = "rec"

func open_skills(tab = ""):
	if tab != "": skill_tab = tab
	var v = _hero_window("skills", "Skills", "m_skills")
	var h = game.hero
	var bar = _row(v, 14)
	for i in 4:
		var id = h.slots[i]
		var t = _tile(bar, "s_" + id if id != "" else "m_skills", "%s  %s" % [SLOT_KEYS[i], D.SKILLS[id].name if id != "" else "Empty"], func():
			skill_slot = i
			open_skills(), 62, 140)
		t.selected = i == skill_slot
		t.tint = D.ELEMENT_COLORS[D.SKILLS[id].el] if id != "" else U.GOLD_DIM
		t.set_card(_skill_card(id, "On " + SLOT_KEYS[i]) if id != "" else {"title": "Empty slot", "lines": []})
	var info = _row(v, 24)
	info.add_child(U.chip(U.icon("m_gem"), "%d" % h.gems, Color(0.5, 1.0, 0.85), "Skill Gems"))
	info.add_child(U.chip(U.icon("m_coins"), str(h.gold), U.GOLD, "Gold"))
	var tabs = _row(v, 10)
	for t in [["rec", "Recommended", "m_star"], ["all", "All skills", "m_skills"]]:
		var b = _button(tabs, t[2], t[1], open_skills.bind(t[0]), 190)
		if t[0] == skill_tab: b.add_theme_color_override("font_color", U.GOLD)
	var box = _scroll(v, Vector2(760, 270))
	var grid = _grid(box, 7, 6)
	var list = D.RECOMMENDED[h.cls] if skill_tab == "rec" else D.SKILLS.keys()
	for id in list:
		var s = D.SKILLS[id]
		var known = id in h.learned
		var on = h.slots.find(id)
		var t = _tile(grid, "s_" + id, s.name, _pick_skill.bind(id), 60, 102)
		t.tint = D.ELEMENT_COLORS[s.el]
		t.dim = not known
		t.selected = on >= 0
		if on >= 0: t.badge = SLOT_KEYS[on]
		var foot = ""
		if known:
			foot = "Click: put on %s    Right-click: forget for %d gold" % [SLOT_KEYS[skill_slot], h.forget_cost()]
			t.right_click = _ask_forget.bind(id)
		elif h.gems > 0: foot = "Click to learn (1 Skill Gem)"
		else: foot = "Needs a Skill Gem"
		t.set_card(_skill_card(id, ("On " + SLOT_KEYS[on]) if on >= 0 else ("Learned" if known else "Not learned"), foot))
	_text(v, "Pick a slot, then click a skill. Gems come from quests, act bosses and rare chests.", U.FAINT, 14)

func _pick_skill(id):
	var h = game.hero
	if id in h.learned:
		h.set_slot(skill_slot, id)
		game.gear_changed()
		open_skills()
	elif h.gems > 0:
		var v = _start("confirm", "Learn this skill?", "m_gem", 0.75)
		_text(v, D.SKILLS[id].name, D.ELEMENT_COLORS[D.SKILLS[id].el], 22, "title")
		_text(v, D.SKILLS[id].desc, U.INK, 15, "body", 420)
		var row = _row(v, 16)
		_button(row, "m_gem", "Use a gem", func():
			if h.learn(id):
				game.gear_changed()
				game.sfx.play("level")
			open_skills(), 180)
		_button(row, "m_close", "Not now", func(): open_skills(), 160)

func _ask_forget(id):
	var h = game.hero
	var v = _start("confirm", "Forget this skill?", "m_gem", 0.75)
	_text(v, D.SKILLS[id].name, D.ELEMENT_COLORS[D.SKILLS[id].el], 22, "title")
	_text(v, "You get the Skill Gem back.", U.FAINT, 15)
	var row = _row(v, 16)
	var yes = _button(row, "m_coins", "Forget  -%d" % h.forget_cost(), func():
		if h.forget(id): game.gear_changed()
		open_skills(), 190)
	yes.disabled = h.gold < h.forget_cost()
	_button(row, "m_close", "Keep it", func(): open_skills(), 160)

# ---------- passive tree ----------
func open_tree():
	var v = _hero_window("tree", "Passive Tree", "m_tree")
	var h = game.hero
	var row = _row(v, 30)
	row.add_child(U.chip(U.icon("m_star"), "%d points" % h.passive_points(), U.GOOD if h.passive_points() > 0 else U.FAINT, "One per level"))
	row.add_child(U.chip(U.icon("m_tree"), "%d taken" % h.passives.size(), U.INK, "Nodes taken"))
	row.add_child(U.chip(U.icon("m_coins"), str(h.gold), U.GOLD, "Gold"))
	var view = TreeView.new()
	view.menus = self
	var zoom_out = _button(row, "", "-", func(): view.zoom(1.0 / 1.25), 40)
	var zoom_in = _button(row, "", "+", func(): view.zoom(1.25), 40)
	_button(row, "m_person", "My start", func():
		view.center()
		view.place(), 130)
	zoom_out.tooltip_text = "Zoom out"
	zoom_in.tooltip_text = "Zoom in"
	v.add_child(view)
	_text(v, "Drag to move, wheel to zoom. Click to take, right-click to refund (%d gold)." % h.refund_cost(), U.FAINT, 14)

# ---------- awakening ----------
func open_awaken():
	var v = _hero_window("awaken", "Awakening", "m_awaken")
	var h = game.hero
	var limit = h.gift_limit()
	var text = "Slay Cerberus on the Road of Pyres to Awaken."
	if limit == 2: text = "Choose 2 gifts.  Slay Thanatos for all 4."
	if limit == 4: text = "Take all four gifts of one path."
	_text(v, text, U.GOLD, 16)
	var row = _row(v, 14)
	for name in B.AWAKENINGS:
		var a = B.AWAKENINGS[name]
		if a.cls != h.cls: continue
		var mine = h.awakening == name
		var locked = limit == 0 or (h.awakening != "" and not mine and not h.gifts.is_empty() and not game.world.is_town)
		var frame = PanelContainer.new()
		frame.add_theme_stylebox_override("panel", U.box(U.SLOT, U.GOOD if mine else U.GOLD_DIM, 2 if mine else 1, 6, 10))
		row.add_child(frame)
		var col = _col(frame, 8)
		_text(col, name, U.GOOD if mine else U.GOLD, 19, "title")
		var gifts = _grid(col, 2, 8)
		for i in a.nodes.size():
			var taken = mine and i in h.gifts
			var key = a.nodes[i][2].keys()[0]
			var t = _tile(gifts, U.stat_icon(key), a.nodes[i][0], func():
				h.take_gift(name, i)
				game.gear_changed()
				open_awaken(), 66, 122)
			t.selected = taken
			t.tint = U.GOOD if taken else U.INK
			t.disabled = locked
			t.set_card({"title": a.nodes[i][0], "color": U.GOOD if taken else U.GOLD, "lines": [[U.stat_icon(key), a.nodes[i][1]]],
				"foot": "Locked" if limit == 0 else ("Switch paths in a hub" if locked else ("Click to return" if taken else "Click to take"))})

# ---------- travel ----------
func _relic_lines(id):
	var out = []
	if Q.from("boss", id) != "": out.append([U.icon("m_relic"), "Boss: " + Q.from("boss", id), Hero.RARITY_COLORS[3]])
	if Q.VAULTS.has(id): out.append([U.icon("m_chest_rare"), "Reliquary: " + Q.from("vault", id), Color(0.75, 0.55, 1.0)])
	return out

func open_waypoint(tab = -1):
	var v = _start("waypoint", "Travel", "m_map")
	if tab >= 0: act_tab = tab
	if act_tab < 0:  # the furthest act reached
		act_tab = 0
		for i in D.ACTS.size():
			if D.ACTS[i].areas[0] in game.hero.unlocked: act_tab = i
	var tabs = _row(v, 8)
	for i in D.ACTS.size():
		var open = D.ACTS[i].areas[0] in game.hero.unlocked
		var t = _tile(tabs, "m_lock", "Act " + ROMAN[i], open_waypoint.bind(i), 36, 60)
		t.tex = U.icon("m_map" if open else "m_lock")
		t.selected = i == act_tab
		t.dim = not open
	var act = D.ACTS[act_tab]
	_text(v, act.name.split(": ")[1], U.GOLD, 20, "title")
	var hub = Hubs.IDS[act_tab]
	var go = _button(v, "m_host", "Hub: " + Hubs.NAMES[act_tab], game.travel.bind(hub), 280)
	go.disabled = not game.hub_open(act_tab) or game.world.area_id == hub
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var grid = _grid(v, 4, 14)
	for id in act.areas:
		var a = D.AREAS[id]
		var open = id in game.hero.unlocked
		var done = id in game.hero.killed
		var t = _tile(grid, "m_lock" if not open else ("m_check" if done else "m_skull"), a.name.trim_suffix(" (optional)") if open else "???",
			game.travel.bind(id), 74, 190)
		t.disabled = not open
		t.tint = U.GOOD if done else Color(1.0, 0.6, 0.45)
		if open:
			t.badge = str(a.level)
			t.set_card({"title": a.name, "sub": "Area level %d" % a.level,
				"lines": [[U.icon("m_skull"), D.BOSSES[a.boss].name + ("  (slain)" if done else ""), U.GOOD if done else Color(1.0, 0.75, 0.5)]] + _relic_lines(id)})

# ---------- bag ----------
const DOLL = ["charm1", "helm", "amulet", "weapon", "body", "offhand", "gloves", "belt", "ring1", "charm2", "boots", "ring2", "", "charm3", ""]
const SLOT_ICON = {"weapon": "i_weapon", "offhand": "i_shield", "helm": "i_helm", "body": "i_body", "gloves": "i_gloves", "boots": "i_boots",
	"belt": "i_belt", "amulet": "i_amulet", "ring1": "i_ring", "ring2": "i_ring", "charm1": "i_charm", "charm2": "i_charm", "charm3": "i_charm"}

func open_inventory():
	var v = _hero_window("inventory", "Bag", "m_bag")
	var h = game.hero
	var selling = game.world.is_town
	var columns = _row(v, 22)

	var doll = _grid(columns, 3, 6)
	doll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	for s in DOLL:
		if s == "":
			var gap = Control.new()
			gap.custom_minimum_size = Vector2(62, 62)
			doll.add_child(gap)
		elif h.gear.has(s):
			var it = h.gear[s]
			var t = _item_tile(doll, it, func():
				h.unequip(s)
				game.gear_changed()
				open_inventory(), 62)
			t.set_card(_item_card(it, false, "" if s == "weapon" else "Click to take off"))
		else:
			var icon = "w_" + D.CLASSES[h.cls].weapon if s == "weapon" else SLOT_ICON[s]
			var t = _tile(doll, icon, "", null, 62)
			t.dim = true
			t.tint = U.GOLD_DIM
			t.set_card({"title": s.rstrip("123").capitalize(), "sub": "Empty"})

	var mid = _col(columns, 8)
	var grid = _grid(mid, 8, 4)
	for i in Hero.BAG_SIZE:
		if i >= h.bag.size():
			var empty = Panel.new()
			empty.custom_minimum_size = Vector2(52, 52)
			empty.add_theme_stylebox_override("panel", U.box(Color(0.075, 0.065, 0.062), Color(0.18, 0.15, 0.11), 1, 6))
			grid.add_child(empty)
			continue
		var it = h.bag[i]
		var t = _item_tile(grid, it, func():
			h.equip(i)
			game.gear_changed()
			open_inventory(), 52)
		var foot = "Click: wear    Right-click: " + ("sell for %d gold" % Hero.sell_price(it) if selling else "discard")
		t.set_card(_item_card(it, true, foot))
		t.right_click = func():
			if selling:
				_sell(i, open_inventory)
				return
			h.bag.remove_at(i)
			game.gear_changed()
			open_inventory.call_deferred()
	var under = _row(mid, 20)
	under.add_child(U.chip(U.icon("m_coins"), str(h.gold), U.GOLD, "Gold"))
	under.add_child(U.chip(U.icon("m_bag"), "%d/%d" % [h.bag.size(), Hero.BAG_SIZE], U.FAINT, "Bag space"))
	if selling:
		_junk_button(under, open_inventory)
	if h.gems > 0:
		var gem = _tile(under, "m_gem", "", open_skills, 44)
		gem.tint = Color(0.5, 1.0, 0.85)
		gem.badge = "x%d" % h.gems
		gem.set_card({"title": "Skill Gem", "color": gem.tint, "lines": [[null, "Learn any one skill."]], "foot": "Click to choose"})

	var right = _col(columns, 5)
	right.custom_minimum_size.x = 190
	var st = h.st
	for s in [["a_life", str(st.life), "Life"], ["a_mana", str(st.mana), "Mana"], ["m_attack", "%d - %d" % [st.min, st.max], "Damage"],
			["a_speed", "%.2f" % st.aps, "Attacks per second"], ["a_crit", "%d%%" % st.crit, "Critical chance"], ["a_inc_dmg", "%d%%" % st.inc_dmg, "Increased damage"],
			["a_armor", str(int(st.armor)), "Armour"], ["a_block", "%d%%" % st.block, "Block"], ["a_move", "%.1f" % st.move, "Movement"], ["a_regen", "%.1f" % st.regen, "Life per second"]]:
		right.add_child(U.chip(U.icon(s[0]), s[1], U.INK, s[2], 20, 16))
	var res = _grid(right, 2, 10)
	for r in [["res_fire", D.ELEMENT_COLORS.fire, "Fire"], ["res_cold", D.ELEMENT_COLORS.cold, "Cold"], ["res_light", D.ELEMENT_COLORS.light, "Lightning"], ["res_chaos", D.ELEMENT_COLORS.chaos, "Chaos"]]:
		res.add_child(U.chip(U.icon("a_" + r[0]), "%d%%" % st[r[0]], r[1], r[2] + " resistance", 20, 16))
	var attrs = _row(right, 10)
	for s in [["a_str", st.str, "Strength"], ["a_dex", st.dex, "Dexterity"], ["a_int", st.int, "Intelligence"]]:
		attrs.add_child(U.chip(U.icon(s[0]), str(s[1]), U.GOLD, s[2], 18, 15))

# ---------- trading ----------
var trade_tab = "buy"

static func _is_junk(it):
	return it.rarity < 2 and it.slot != "charm"

func _junk_button(parent, again):
	var h = game.hero
	var total = 0
	for it in h.bag:
		if _is_junk(it): total += Hero.sell_price(it)
	var b = _button(parent, "m_sell", "Sell junk  +%d" % total if total > 0 else "Sell junk", func():
		for i in range(h.bag.size() - 1, -1, -1):
			if _is_junk(h.bag[i]): game.sell(i)
		again.call(), 190)
	b.tooltip_text = "Sells all Normal and Magic gear in the bag"
	b.disabled = total == 0

# sell one item from the bag, asking first about anything good
func _sell(i, again):
	var it = game.hero.bag[i]
	if it.rarity < 2:
		game.sell(i)
		again.call_deferred()
		return
	var v = _start("confirm", "Sell this?", "m_coins", 0.75)
	_text(v, it.name, Hero.RARITY_COLORS[it.rarity], 22, "title")
	_text(v, "%s, level %d" % [Hero.RARITY_NAMES[it.rarity], it.ilvl], U.FAINT, 15)
	var row = _row(v, 16)
	_button(row, "m_sell", "Sell  +%d" % Hero.sell_price(it), func():
		game.sell(game.hero.bag.find(it))
		again.call(), 180)
	_button(row, "m_close", "Keep it", func(): again.call(), 160)

func _priced(grid, it, cost, affordable, foot, action):
	var col = _col(grid, 2)
	var t = _item_tile(col, it, action, 76)
	t.set_card(_item_card(it, true, foot))
	var price = U.chip(U.icon("m_coins"), str(cost), U.GOLD if affordable else U.BAD, "", 16, 15)
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(price)
	return t

func open_vendor(tab = ""):
	if tab != "": trade_tab = tab
	var who = "Trader"
	var person = null
	for n in game.world.npcs:
		if n.role == "vendor":
			person = n
			who = n.name
	var v = _start("vendor", who, "m_coins")
	var h = game.hero
	var top = _row(v, 24)
	top.add_child(U.chip(U.icon("m_coins"), str(h.gold), U.GOLD, "Your gold", 26, 22))
	top.add_child(U.chip(U.icon("m_bag"), "%d/%d" % [h.bag.size(), Hero.BAG_SIZE], U.FAINT, "Bag space"))
	var tabs = _row(v, 8)
	for t in [["buy", "m_coins", "Buy"], ["sell", "m_sell", "Sell"], ["back", "m_buyback", "Buy back"]]:
		var tile = _tile(tabs, t[1], t[2], open_vendor.bind(t[0]), 44, 90)
		tile.selected = trade_tab == t[0]
	var grid = _grid(v, 8 if trade_tab == "sell" else 4, 12)
	grid.custom_minimum_size = Vector2(0, 200)
	if trade_tab == "buy":
		for i in game.stock.size():
			var it = game.stock[i]
			var cost = Hero.price(it)
			var t = _priced(grid, it, cost, h.gold >= cost, "Click to buy" if h.gold >= cost else "Not enough gold", func():
				if h.gold >= cost and h.bag.size() < Hero.BAG_SIZE:
					h.gold -= cost
					h.bag.append(it)
					game.stock.remove_at(i)
					game.gear_changed()
					open_vendor())
			t.disabled = h.gold < cost
	elif trade_tab == "sell":
		for i in h.bag.size():
			var it = h.bag[i]
			_priced(grid, it, Hero.sell_price(it), true, "Click to sell", func(): _sell(i, open_vendor))
		if h.bag.is_empty(): _text(v, "Your bag is empty", U.FAINT)
		_junk_button(_row(v), open_vendor)
	else:
		for k in game.buyback.size():
			var it = game.buyback[k]
			var cost = Hero.sell_price(it)
			var t = _priced(grid, it, cost, h.gold >= cost, "Click to buy it back" if h.gold >= cost else "Not enough gold", func():
				game.buy_back(k)
				open_vendor())
			t.disabled = h.gold < cost
		if game.buyback.is_empty(): _text(v, "Nothing sold yet", U.FAINT)
	if person != null: _button(v, "m_talk", "Talk", open_talk.bind(person), 160).size_flags_horizontal = Control.SIZE_SHRINK_CENTER

# ---------- stash ----------
func open_stash():
	var v = _start("stash", "Stash", "m_chest")
	var h = game.hero
	var items = Stash.load_items(h.sandbox)
	var columns = _row(v, 26)
	var left = _col(columns, 6)
	left.add_child(U.chip(U.icon("m_chest"), "%d/%d" % [items.size(), Stash.SIZE], U.GOLD, "In the stash (shared by your hunters)"))
	var box = _scroll(left, Vector2(470, 330))
	var chest = _grid(box, 8, 4)
	for i in items.size():
		var it = items[i]
		h._fix_ints(it)
		var t = _item_tile(chest, it, func():
			if Stash.take(h, i): game.gear_changed()
			open_stash(), 52)
		t.set_card(_item_card(it, true, "Click: take" if h.bag.size() < Hero.BAG_SIZE else "Your bag is full"))
	if items.is_empty(): _text(left, "Empty. Click something in your bag to store it.", U.FAINT, 14)
	var right = _col(columns, 6)
	right.add_child(U.chip(U.icon("m_bag"), "%d/%d" % [h.bag.size(), Hero.BAG_SIZE], U.FAINT, "Your bag"))
	var bag_box = _scroll(right, Vector2(300, 330))
	var bag = _grid(bag_box, 5, 4)
	for i in h.bag.size():
		var it = h.bag[i]
		var t = _item_tile(bag, it, func():
			if Stash.put(h, i): game.gear_changed()
			open_stash(), 52)
		t.set_card(_item_card(it, true, "Click: store"))
	var all = _button(v, "m_chest", "Store everything", func():
		while not h.bag.is_empty() and Stash.put(h, h.bag.size() - 1): pass
		game.gear_changed()
		open_stash(), 230)
	all.disabled = h.bag.is_empty()
	all.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

# ---------- quests ----------
var quest_tab = -1  # act shown in the log; 5 is the list of relics
var quest_open = ""

func _reward_row(parent, q):
	var pay = Q.pay(q)
	var row = _row(parent, 18)
	row.add_child(U.chip(U.icon("m_coins"), str(pay.gold), U.GOLD, "Gold"))
	row.add_child(U.chip(U.icon("m_star"), str(pay.xp), Color(0.7, 0.9, 1.0), "Experience"))
	if pay.gem > 0:
		row.add_child(U.chip(U.icon("m_gem"), "Skill Gem", Color(0.5, 1.0, 0.85), "Lets you learn any skill"))
	if pay.unique == "":
		row.add_child(U.chip(U.icon("m_bag"), "Rare item", Hero.RARITY_COLORS[2], "Reward"))
	else:
		var t = _item_tile(row, Hero.unique_item(pay.unique, pay.ilvl), null, 46)
		t.set_card(_item_card(Hero.unique_item(pay.unique, pay.ilvl), true))

# one quest, at the person who gives it
func open_quest(id, person):
	var q = Q.quest(id)
	var st = Q.state(game.hero, q)
	var v = _start("talk", q.title, "m_quest", 0.45)
	_text(v, person.name, U.FAINT, 15)
	_text(v, q.thanks if st == "ready" else q.ask, U.INK, 19, "body", 520).custom_minimum_size.y = 60
	_text(v, Q.goal_text(q) + ("" if q.need == 1 or st == "new" else "   %d/%d" % [Q.count(game.hero, q), q.need]), U.GOLD, 16, "body", 520)
	_reward_row(v, q)
	var row = _row(v, 16)
	if st == "new":
		_button(row, "m_check", "Accept", func():
			game.accept_quest(id)
			open_talk(person), 180)
	elif st == "ready":
		var full = game.hero.bag.size() >= Hero.BAG_SIZE
		var b = _button(row, "m_check", "Bag is full" if full else "Claim reward", func():
			if game.claim_quest(id): open_talk(person, q.thanks), 200)
		b.disabled = full
	_button(row, "m_exit", "Back", open_talk.bind(person), 140)

func open_quests(tab = -1, show = ""):
	var here = game.world.area_id
	if tab >= 0: quest_tab = tab
	if quest_tab < 0:
		quest_tab = 0
		for i in D.ACTS.size():
			if here in D.ACTS[i].areas or here == Hubs.IDS[i]: quest_tab = i
	quest_open = show
	var v = _start("quests", "Quest Log", "m_quest")
	var h = game.hero
	var tabs = _row(v, 8)
	for i in 6:
		var t = _tile(tabs, "m_quest" if i < 5 else "m_relic", "Act " + ROMAN[i] if i < 5 else "Relics", open_quests.bind(i), 36, 66)
		t.selected = i == quest_tab
	if quest_tab == 5:
		_relics(v)
		return
	var columns = _row(v, 18)
	var list = _col(columns, 5)
	list.custom_minimum_size = Vector2(320, 300)
	var first = ""
	var shown = []
	for q in Q.all():
		if q.act != quest_tab: continue
		var st = Q.state(h, q)
		if st == "locked": continue
		shown.append(q.id)
		if first == "" and st in ["ready", "on"]: first = q.id
	if quest_open == "": quest_open = first if first != "" else (shown[0] if shown else "")
	for id in shown:
		var q = Q.quest(id)
		var st = Q.state(h, q)
		var mark = {"new": "!", "on": "", "ready": "?", "paid": ""}[st]
		var b = _button(list, "m_check" if st == "paid" else ("m_star" if q.main else "m_quest"), q.title + ("  " + mark if mark != "" else ""), open_quests.bind(-1, id), 320)
		b.add_theme_color_override("font_color", {"new": Color(1.0, 0.82, 0.3), "on": U.INK, "ready": Color(0.55, 1.0, 0.55), "paid": U.FAINT}[st])
		if id == quest_open: b.add_theme_color_override("font_color", U.GOLD)
	if shown.is_empty(): _text(list, "This act is not open yet", U.FAINT)
	var side = _col(columns, 10)
	side.custom_minimum_size.x = 360
	if quest_open == "": return
	var q = Q.quest(quest_open)
	var st = Q.state(h, q)
	_text(side, q.title, U.GOLD, 22, "title")
	_text(side, "Main quest" if q.main else "Side quest", U.FAINT, 14)
	_text(side, Q.goal_text(q), U.INK, 17, "body", 360)
	var who = "?"
	for p in Hubs.people(Hubs.IDS[q.act]):
		if p.id == q.giver: who = p.name
	var status = {"new": "Ask %s in %s", "on": "For %s in %s", "ready": "Hand in to %s in %s", "paid": "Done for %s in %s"}[st] % [who, Hubs.NAMES[q.act]]
	if st == "on" and q.need > 1: status = "%d / %d    " % [Q.count(h, q), q.need] + status
	_text(side, status, Color(0.55, 1.0, 0.55) if st == "ready" else U.FAINT, 15, "body", 360)
	if st != "paid": _reward_row(side, q)

# every unique and where it comes from
func _relics(v):
	_text(v, "Every unique has one home. Hover to see it.", U.FAINT, 15)
	var grid = _grid(v, 9, 8)
	var mine = {}
	for it in game.hero.bag + game.hero.gear.values():
		if it.rarity == 3: mine[it.name] = true
	for u in Q.UNIQUES:
		var lv = D.AREAS[u[6]].level + 1 if u[5] != "quest" else Q.pay(Q.quest(u[6])).ilvl
		var item = Hero.unique_item(u[0], lv)
		var t = _item_tile(grid, item, null, 50)
		var card = _item_card(item, false, Q.source_text(u))
		t.set_card(card)
		if mine.has(u[0]): t.badge = "*"

# ---------- talking ----------
func open_talk(person, said = ""):
	if person == null: return
	var v = _start("talk", person.name, person.icon, 0.35)
	var won = Hubs.LAST_AREA[Hubs.act(game.world.area_id)] in game.hero.killed
	_text(v, person.title, U.FAINT, 15)
	var words = said if said != "" else (person.greet_won if won else person.greet)
	var line = _text(v, words, U.INK, 19, "body", 520)
	line.custom_minimum_size.y = 84
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var topics = person.topics.duplicate()
	if won and not person.won.is_empty(): topics.append(person.won)
	var list = _grid(v, 2, 8)
	for t in topics:
		var b = _button(list, "m_talk", t[0], open_talk.bind(person, t[1]), 250)
		b.disabled = said == t[1]
	for q in Q.all():
		if q.act != Hubs.act(game.world.area_id) or q.giver != person.id: continue
		var st = Q.state(game.hero, q)
		if st in ["locked", "paid"]: continue
		var b = _button(v, "m_quest", {"new": "!  ", "on": "", "ready": "?  "}[st] + q.title, open_quest.bind(q.id, person), 508)
		b.add_theme_color_override("font_color", {"new": Color(1.0, 0.82, 0.3), "on": U.INK, "ready": Color(0.55, 1.0, 0.55)}[st])
	var row = _row(v, 16)
	if person.role == "vendor": _button(row, "m_coins", "Trade", open_vendor.bind("buy"), 160)
	elif person.role == "smith": _button(row, "m_anvil", "Craft", open_smith, 160)
	_button(row, "m_exit", "Goodbye", close, 160)

# ---------- the smith ----------
func _cost_row(parent, cost, gold):
	var h = game.hero
	var row = _row(parent, 16)
	for k in cost:
		var have = h.parts.get(k, 0)
		var icon = "p_" + k if U.icon("p_" + k) != null else "m_relic"
		row.add_child(U.chip(U.icon(icon), "%d/%d" % [have, cost[k]], U.GOOD if have >= cost[k] else U.BAD, C.TROPHIES.get(k, "Moonsilver" if k == "moon" else C.PARTS.get(k, {}).get("name", k))))
	row.add_child(U.chip(U.icon("m_coins"), str(gold), U.GOOD if h.gold >= gold else U.BAD, "Gold"))
	return row

func _cost_lines(cost, gold):
	var h = game.hero
	var lines = []
	for k in cost:
		var have = h.parts.get(k, 0)
		var name = C.PARTS[k].name if C.PARTS.has(k) else ("Moonsilver" if k == "moon" else C.TROPHIES.get(k, k))
		var icon = "p_" + k if U.icon("p_" + k) != null else "m_relic"
		lines.append([U.icon(icon), "%s  %d/%d" % [name, have, cost[k]], U.GOOD if have >= cost[k] else U.BAD])
	lines.append([U.icon("m_coins"), "%d gold" % gold, U.GOOD if h.gold >= gold else U.BAD])
	return lines

func open_smith(tab = ""):
	if tab != "": smith_tab = tab
	var smith = null
	for n in game.world.npcs:
		if n.role == "smith": smith = n
	var v = _start("smith", smith.name if smith != null else "Smith", "m_anvil")
	if smith != null: _button(v, "m_talk", "Talk", open_talk.bind(smith), 160).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var h = game.hero
	var have = _row(v, 18)
	have.add_child(U.chip(U.icon("m_coins"), str(h.gold), U.GOLD, "Gold"))
	for k in C.PARTS:
		have.add_child(U.chip(U.icon("p_" + k), str(h.parts.get(k, 0)), C.PARTS[k].color, "%s  -  from %s" % [C.PARTS[k].name, C.PARTS[k].from.get_slice(", ", 0) + " and others"]))
	if h.hunt_open(): have.add_child(U.chip(U.icon("p_moon"), str(h.parts.get("moon", 0)), Color(0.75, 0.9, 1.0), "Moonsilver"))
	var tabs = _row(v, 10)
	for t in [["relic", "m_relic", "Relics"], ["temper", "m_temper", "Temper"], ["imbue", "m_imbue", "Imbue"]]:
		var tile = _tile(tabs, t[1], t[2], open_smith.bind(t[0]), 44, 80)
		tile.selected = smith_tab == t[0]
	if smith_tab == "relic":
		var list = _scroll(v, Vector2(640, 330))
		var grid = _grid(list, 8, 10)
		# relics you can work on come first
		var order = C.RELICS.keys()
		var mine = order.filter(func(b): return h.parts.get(b, 0) > 0)
		for boss in mine + order.filter(func(b): return not b in mine):
			var r = C.RELICS[boss]
			var cost = h.relic_cost(boss)
			var ok = h.has_parts(cost, r.gold) and h.bag.size() < Hero.BAG_SIZE
			var kind = r.get("type", D.CLASSES[h.cls].weapon if r.slot == "weapon" else r.slot)
			var icon = U.icon("w_" + D.CLASSES[h.cls].weapon) if r.slot == "weapon" else U.icon("i_" + str(kind))
			if icon == null: icon = U.icon("i_" + r.slot.rstrip("123"))
			var t = _tile(grid, icon, "", func():
				if h.make_relic(boss): _crafted("relic"), 66)
			t.tint = Hero.RARITY_COLORS[3]
			t.dim = not ok
			var lines = []
			for k in r.stats: lines.append([U.stat_icon(k), Hero.stat_text(k, r.stats[k])])
			lines.append([null, "Cost", U.FAINT])
			lines.append_array(_cost_lines(cost, r.gold))
			t.set_card({"title": r.name, "color": Hero.RARITY_COLORS[3], "sub": "From " + D.BOSSES[boss].name, "lines": lines})
		_text(v, "Each boss trophy makes one kind of relic.", U.FAINT, 14)
		return
	var slots = _row(v, 6)
	if not h.gear.has(smith_slot): smith_slot = "weapon"
	for s in Hero.SLOTS:
		if s.begins_with("charm") or not h.gear.has(s): continue
		var it = h.gear[s]
		var t = _item_tile(slots, it, func():
			smith_slot = s
			open_smith(), 56)
		t.selected = smith_slot == s
		t.set_card(_item_card(it))
	var item = h.gear[smith_slot]
	var shown = _row(v)
	shown.add_child(U.card(_item_card(item)))
	if smith_tab == "temper":
		if item.get("temper", 0) >= BAL.TEMPER_MOON_MAX:
			_text(v, "Fully tempered.", U.GOLD)
		else:
			var c = h.temper_cost(item)
			_cost_row(v, c.parts, c.gold)
			var b = _button(v, "m_temper", "Temper to +%d" % (item.get("temper", 0) + 1), func():
				if h.temper(smith_slot): _crafted("temper"), 240)
			b.disabled = not h.has_parts(c.parts, c.gold)
	else:
		var row = _row(v, 16)
		for part in C.IMBUE:
			var col = _col(row, 6)
			col.add_child(U.picture(U.icon("p_" + part), 28, C.PARTS[part].color))
			for key in C.IMBUE[part]:
				var what = D.AFFIXES[key][0].replace("%d%%", "%").replace("+%d", "+").replace("%d ", "").replace("Adds ", "added ")
				var t = _tile(col, U.stat_icon(key), "", func():
					if h.imbue(smith_slot, part, key): _crafted("imbue"), 46)
				t.tint = C.PARTS[part].color
				t.disabled = not h.has_parts({part: BAL.IMBUE_PARTS}, BAL.IMBUE_GOLD)
				t.selected = item.get("imbue", "") == key
				var lines = [[U.stat_icon(key), what]]
				lines.append_array(_cost_lines({part: BAL.IMBUE_PARTS}, BAL.IMBUE_GOLD))
				t.set_card({"title": "Imbue", "color": C.PARTS[part].color, "lines": lines})
		_text(v, "One imbued line per item.", U.FAINT, 14)

func _crafted(tab):
	game.sfx.play("level")
	game.gear_changed()
	game._save()
	open_smith(tab)
