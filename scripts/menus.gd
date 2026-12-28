extends Control
# All menu screens. Each open_*() builds its screen from scratch.

const D = preload("res://scripts/data.gd")
const Hero = preload("res://scripts/hero.gd")
const B = preload("res://scripts/build.gd")
const TreeView = preload("res://scripts/tree_view.gd")
const C = preload("res://scripts/craft.gd")
const BAL = preload("res://scripts/balance.gd")
const H = preload("res://scripts/hunt.gd")
const D2 = preload("res://scripts/data.gd")
const Settings = preload("res://scripts/settings.gd")

var game
var current = ""
var confirm_delete = -1

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var theme_ = Theme.new()
	theme_.default_font_size = 15
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var s = _box({"normal": Color(0.16, 0.14, 0.13), "hover": Color(0.28, 0.23, 0.16), "pressed": Color(0.35, 0.28, 0.16), "disabled": Color(0.11, 0.11, 0.11), "focus": Color(0, 0, 0, 0)}[state], Color(0.55, 0.45, 0.28))
		theme_.set_stylebox(state, "Button", s)
	theme_.set_stylebox("panel", "PanelContainer", _box(Color(0.07, 0.065, 0.07, 0.97), Color(0.6, 0.5, 0.3)))
	theme_.set_stylebox("panel", "TooltipPanel", _box(Color(0.03, 0.03, 0.04, 0.98), Color(0.6, 0.5, 0.3)))
	theme = theme_
	visible = false

func _box(bg, border):
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_content_margin_all(8)
	s.set_corner_radius_all(3)
	return s

func close():
	current = ""
	visible = false
	for c in get_children(): c.queue_free()

func _start(name, title, dim = 0.6):
	close()
	current = name
	visible = true
	var shade = ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.03, dim)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel = PanelContainer.new()
	center.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var l = _label(v, title, Color(0.95, 0.82, 0.5), 28)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return v

func _label(parent, text, color = Color(0.88, 0.86, 0.82), fs = 15, width = 0):
	var l = Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", fs)
	if width > 0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = width
	parent.add_child(l)
	return l

func _button(parent, text, action, width = 260, color = null, tip = ""):
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 34)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	b.clip_text = true
	if color != null:
		b.add_theme_color_override("font_color", color)
		b.add_theme_color_override("font_hover_color", color.lightened(0.2))
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _scroll(parent, size):
	var sc = ScrollContainer.new()
	sc.custom_minimum_size = size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)
	var box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	sc.add_child(box)
	return box

func _row(parent):
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(h)
	return h

# ---------- screens ----------
func open_title(note = ""):
	var v = _start("title", "LIFEHUNT", 0.92)
	_label(v, "Five acts, forty bosses, and the Hunt that follows").horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if note != "":
		_label(v, note, Color(1, 0.55, 0.45), 14, 420).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in 3:
		var row = _row(v)
		var d = Hero.peek(i)
		if d == null:
			_button(row, "Slot %d:  New character" % (i + 1), open_create.bind(i), 420)
		else:
			_button(row, "%s  -  Level %d %s" % [d.char_name, d.level, D.CLASSES[d.cls].name], game.continue_slot.bind(i), 320)
			_button(row, "Confirm delete" if confirm_delete == i else "Delete", _delete.bind(i), 90, Color(1, 0.45, 0.4))
	_button(v, "Co-op with friends", open_coop, 420, Color(0.6, 1.0, 0.7)).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_sound_buttons(v, open_title)
	_button(v, "Quit", func(): get_tree().quit(), 420).size_flags_horizontal = Control.SIZE_SHRINK_CENTER

func _delete(i):
	if confirm_delete == i:
		DirAccess.remove_absolute(Hero.path(i))
		confirm_delete = -1
	else:
		confirm_delete = i
	open_title()

func open_create(slot):
	var v = _start("create", "Choose your class", 0.92)
	var name_edit = LineEdit.new()
	name_edit.placeholder_text = "Character name (optional)"
	name_edit.max_length = 16
	name_edit.custom_minimum_size.x = 300
	name_edit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(name_edit)
	var test_box = OptionButton.new()
	for option in [["Normal start", 0], ["Test hunter, level 24  (Acts 1 and 2)", 24], ["Test hunter, level 38  (Acts 3 and 4)", 38], ["Test hunter, level 50  (Act 5)", 50]]:
		test_box.add_item(option[0])
		test_box.set_item_metadata(test_box.item_count - 1, option[1])
	test_box.tooltip_text = "A test hunter has all Hearts and waypoints, plus essence, parts and gear"
	test_box.focus_mode = Control.FOCUS_NONE
	test_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(test_box)
	var grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	v.add_child(grid)
	for id in D.CLASSES:
		var c = D.CLASSES[id]
		var card = VBoxContainer.new()
		grid.add_child(card)
		_button(card, c.name, func(): game.new_character(id, name_edit.text.strip_edges(), slot, test_box.get_selected_metadata()), 300, c.color.lightened(0.35))
		_label(card, c.desc, Color(0.85, 0.83, 0.78), 13, 300)
		var names = c.skills.map(func(s): return D.SKILLS[s].name)
		_label(card, "Skills: " + ", ".join(names), Color(0.6, 0.8, 1.0), 12, 300)
		_label(card, "Awakenings: " + ", ".join(B.AWAKENINGS.keys().filter(func(k): return B.AWAKENINGS[k].cls == id)), Color(0.7, 0.62, 0.45), 12, 300)
	_button(v, "Back", open_title, 200).size_flags_horizontal = Control.SIZE_SHRINK_CENTER

var address = ""

func open_coop(note = ""):
	var v = _start("coop", "Co-op", 0.92)
	if note != "": _label(v, note, Color(1, 0.55, 0.45), 14, 480)
	_label(v, "1.  Everyone installs Radmin VPN and joins the same Radmin network.\n2.  One player hosts. The others type the host's Radmin address and join.\nThe first time you host, allow Lifehunt through the Windows firewall (tick both boxes).", Color(0.85, 0.83, 0.78), 14, 480)
	_label(v, "Host's address (only needed to join)", Color(0.95, 0.82, 0.5))
	var edit = LineEdit.new()
	edit.placeholder_text = "for example 26.12.34.56"
	edit.text = address
	edit.text_changed.connect(func(t): address = t)
	v.add_child(edit)
	var any = false
	for i in 3:
		var d = Hero.peek(i)
		if d == null: continue
		any = true
		var row = _row(v)
		_label(row, "%s  -  Level %d %s" % [d.char_name, d.level, D.CLASSES[d.cls].name]).custom_minimum_size.x = 250
		_button(row, "Host", game.host_slot.bind(i), 110)
		_button(row, "Join", func():
			if address.strip_edges() == "": open_coop("Type the host's address first.")
			else: game.join_game(i, address), 110)
	if not any:
		_label(v, "Make a character first, then come back here.", Color(1, 0.8, 0.4))
	_button(v, "Back", open_title, 200).size_flags_horizontal = Control.SIZE_SHRINK_CENTER

func open_connecting(to):
	var v = _start("connecting", "Joining...", 0.95)
	_label(v, "Looking for the host at " + to).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(v, "Cancel", game.to_title, 260)

func open_party():
	var v = _start("party", "Your game is open")
	var list = game.net.addresses()
	var radmin = list.any(func(a): return "Radmin" in a)
	_label(v, "Give your friends this address:" if not list.is_empty() else "No network address found.")
	for a in list:
		_label(v, a, Color(0.6, 1.0, 0.7), 22)
	if not radmin:
		_label(v, "No Radmin address found. Start Radmin VPN and join your network so friends elsewhere can reach you.", Color(1, 0.8, 0.4), 14, 460)
	_label(v, "Players now: %d of %d" % [1 + game.guests.size(), game.net.MAX_PLAYERS])
	_button(v, "Start hunting", close, 460)

func open_pause():
	var v = _start("pause", "Menu" if game.net.active() else "Paused")
	_label(v, "Move  WASD          Aim  mouse\nAttack  left click     Skills  right click, Q, E, R\nSprint  Shift         Dodge roll  Space         Flasks  1, 2\nPick up / use  F      Inventory  I\nVillage portal  T      Fullscreen  F11")
	_button(v, "Resume", close)
	_button(v, "Hearts  (H)", open_hearts)
	_button(v, "Living tree  (P)", open_tree)
	_button(v, "Awakening  (U)", open_awaken)
	if not game.is_client():
		_button(v, "Show invite address" if game.net.active() else "Open to friends (co-op)", func():
			if game.open_to_friends(): open_party())
	_sound_buttons(v, open_pause)
	_button(v, "Save and leave" if game.net.active() else "Save and quit to title", func(): game.to_title())

func _sound_buttons(parent, again):
	var row = _row(parent)
	var level = game.music.level
	_button(row, "Music: " + ("off" if level == 0 else "%d%%" % (level * 25)), func():
		game.music.set_level((level + 1) % 5)
		Settings.save_from(game)
		again.call(), 140)
	_button(row, "Graphics: " + ["low", "medium", "high"][game.view.three.quality], func():
		game.view.three.apply_quality((game.view.three.quality + 1) % 3)
		Settings.save_from(game)
		open_pause())
	_button(row, "FPS: " + ("on" if game.hud.show_fps else "off"), func():
		game.hud.show_fps = not game.hud.show_fps
		Settings.save_from(game)
		open_pause())
	_button(row, "Sounds: " + ("off" if game.sfx.muted else "on"), func():
		game.sfx.muted = not game.sfx.muted
		Settings.save_from(game)
		again.call(), 140)

func open_hunt(want = 0):
	var v = _start("hunt", "The Hunt Drum")
	var h = game.hero
	var offers = game.hunt_offers(want)
	var night = game.night
	var top = mini(h.hunt_best + 1, H.MAX_NIGHT)
	_label(v, "Quarries taken: %d      Deepest night: %d      Moonsilver: %d" % [h.hunt_kills, h.hunt_best, h.parts.get("moon", 0)], Color(1, 0.85, 0.4), 14).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pick = _row(v)
	_button(pick, "<", open_hunt.bind(night - 1), 50).disabled = night <= 1
	var l = _label(pick, "Night %d   (monster level %d)" % [night, H.level_of(night)], Color(0.75, 0.9, 1.0), 18)
	l.custom_minimum_size.x = 300
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(pick, ">", open_hunt.bind(night + 1), 50).disabled = night >= top
	var row = _row(v)
	for c in offers:
		var col = VBoxContainer.new()
		col.custom_minimum_size.x = 300
		row.add_child(col)
		var boss = D2.BOSSES[c.boss]
		_label(col, boss.name, Color(1.0, 0.75, 0.4), 16, 300).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label(col, "Hunting ground: " + D2.AREAS[H.home_of(c.boss)].name, Color(0.7, 0.68, 0.64), 12, 300)
		for o in c.omens:
			_label(col, H.OMENS[o].name, Color(1.0, 0.5, 0.45), 14)
			_label(col, H.OMENS[o].text, Color(0.82, 0.8, 0.76), 12, 300)
		_label(col, "Moonsilver: %d  (%d before moonset)" % [H.moonsilver(c, false), H.moonsilver(c, true)], Color(0.75, 0.9, 1.0), 13, 300)
		_label(col, "Trophy: " + C.TROPHIES[c.boss], Color(1, 0.85, 0.4), 13, 300)
		_button(col, "Hunt", game.start_hunt.bind(c), 300)
	_label(v, "Find three tracks to draw the quarry out. Each new night you clear opens the next, up to night %d.\nMoonsilver tempers gear past +5 at the smith." % H.MAX_NIGHT, Color(0.65, 0.65, 0.65), 13).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(v, "Close  (Esc)", close, 300).size_flags_horizontal = Control.SIZE_SHRINK_CENTER

func open_ending():
	var v = _start("ending", "The First Hunter Falls", 0.85)
	_label(v, "Before there were kings or villages he hunted these lands, and every monster you met was something he left alive.\nNow the drum in the camp is yours.", Color(0.9, 0.87, 0.8), 16, 560).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label(v, "THE HUNT IS OPEN", Color(0.75, 0.9, 1.0), 22).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label(v, "Beat the Hunt Drum in the village to choose your quarry.", Color(0.8, 0.8, 0.8), 14).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(v, "Continue", close, 300).size_flags_horizontal = Control.SIZE_SHRINK_CENTER

func open_dead():
	var v = _start("dead", "The hunter has become the hunted")
	_label(v, "You keep your gear and lose 10% of your gold.\nThe area will reset.").horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if game.is_client():
		_label(v, "Waiting for the host...", Color(0.7, 0.7, 0.7)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_button(v, "Leave the game", func(): game.to_title())
	else:
		_button(v, "Return to the village", game.respawn)

func _skill_name(i):
	return D.SKILLS[D.CLASSES[game.hero.cls].skills[i]].name

func open_hearts():
	var v = _start("hearts", "Hearts")
	var h = game.hero
	var owned = h.owned_hearts()
	_label(v, ("Each skill holds 2 Hearts." if h.heart_slots() > 1 else "Each skill holds 1 Heart (2 from level 12).") + " A Heart can be in only one skill.", Color(0.8, 0.78, 0.74), 14)
	if owned.is_empty():
		_label(v, "Slay a boss to claim its Heart.", Color(1, 0.8, 0.4))
	var box = _scroll(v, Vector2(830, 430))
	var grid = GridContainer.new()
	grid.columns = 5
	box.add_child(grid)
	_label(grid, "")
	for i in 4:
		_label(grid, _skill_name(i) + ("" if h.skill_unlocked(i) else "  (Lv %d)" % D.SKILL_UNLOCK[i]), Color(0.6, 0.8, 1.0), 14)
	for id in owned:
		var heart = B.HEARTS[id]
		var have = true
		_label(grid, heart.name, heart.color, 15).custom_minimum_size.x = 150
		for i in 4:
			var on = id in h.hearts_in(i)
			var b = _button(grid, "In use" if on else "-", func():
				h.set_heart(i, id)
				game.gear_changed()
				open_hearts(), 150, Color(0.5, 1.0, 0.5) if on else Color(0.55, 0.55, 0.55), heart.text)
			b.custom_minimum_size.y = 30
			b.disabled = not have
	_label(box, "", Color.WHITE, 6)
	for id in owned:
		_label(box, "%s: %s" % [B.HEARTS[id].name, B.HEARTS[id].text], B.HEARTS[id].color, 13)
	if owned.size() < B.HEARTS.size():
		_label(v, "%d more Hearts are still out there." % (B.HEARTS.size() - owned.size()), Color(0.6, 0.6, 0.6), 13)
	_button(v, "Close  (H)", close, 300).size_flags_horizontal = Control.SIZE_SHRINK_CENTER

func open_tree():
	var v = _start("tree", "The %s's Banyan" % D.CLASSES[game.hero.cls].name)
	var row = _row(v)
	for k in B.ESSENCE:
		_label(row, "%s essence: %d     " % [B.ESSENCE_NAMES[k], game.hero.essence[k]], B.ESSENCE_COLORS[k], 16)
	var view = TreeView.new()
	view.menus = self
	v.add_child(view)
	_label(v, "Kills give essence: beasts give Blood, ghosts give Spirit, the dead give Bone. Bosses give all three.", Color(0.7, 0.68, 0.64), 13).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var buttons = _row(v)
	var prune = _button(buttons, "Prune the tree (essence returned)", func():
		game.hero.prune()
		game.gear_changed()
		open_tree(), 320)
	prune.disabled = not game.world.is_town
	if prune.disabled: prune.text = "Pruning only in the village"
	_button(buttons, "Close  (P)", close, 200)

func open_awaken():
	var v = _start("awaken", "Awakening")
	var h = game.hero
	var limit = h.gift_limit()
	var text = "Slay Cerberus on the Road of Pyres to Awaken."
	if limit == 2: text = "Choose one Awakening and two of its gifts. Thanatos holds the rest."
	if limit == 4: text = "Your power is complete: take all four gifts of one Awakening."
	_label(v, text, Color(1, 0.85, 0.5), 15).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row = _row(v)
	for name in B.AWAKENINGS:
		var a = B.AWAKENINGS[name]
		if a.cls != h.cls: continue
		var col = VBoxContainer.new()
		row.add_child(col)
		var mine = h.awakening == name
		var locked = limit == 0 or (h.awakening != "" and not mine and not h.gifts.is_empty() and not game.world.is_town)
		_label(col, name, Color(0.6, 1.0, 0.6) if mine else Color(0.95, 0.82, 0.5), 19).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for i in a.nodes.size():
			var taken = mine and i in h.gifts
			var b = _button(col, ("* " if taken else "") + a.nodes[i][0], func():
				h.take_gift(name, i)
				game.gear_changed()
				open_awaken(), 300, Color(0.5, 1.0, 0.5) if taken else null)
			b.disabled = locked
			_label(col, a.nodes[i][1], Color(0.8, 0.78, 0.74), 12, 300)
	_label(v, "Click a gift to take or return it. Changing to another Awakening can only be done in the village.", Color(0.65, 0.65, 0.65), 13).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(v, "Close  (U)", close, 300).size_flags_horizontal = Control.SIZE_SHRINK_CENTER

var act_tab = -1

func open_waypoint(tab = -1):
	var v = _start("waypoint", "Waypoint")
	if tab >= 0: act_tab = tab
	if act_tab < 0:  # the furthest act reached
		act_tab = 0
		for i in D.ACTS.size():
			if D.ACTS[i].areas[0] in game.hero.unlocked: act_tab = i
	var tabs = _row(v)
	for i in D.ACTS.size():
		_button(tabs, "Act %d" % (i + 1), open_waypoint.bind(i), 140, Color(1, 0.85, 0.4) if i == act_tab else null)
	for act in [D.ACTS[act_tab]]:
		_label(v, act.name, Color(0.6, 0.85, 1.0), 17)
		for id in act.areas:
			var a = D.AREAS[id]
			var open = id in game.hero.unlocked
			var done = "   (boss slain)" if id in game.hero.killed else ""
			var b = _button(v, "%s   -  area level %d%s" % [a.name, a.level, done] if open else "???", game.travel.bind(id), 440)
			b.disabled = not open
	_button(v, "Close", close, 440)

func _tip(item, with_compare):
	var t = "%s\n%s item, item level %d\n" % [item.name, Hero.RARITY_NAMES[item.rarity], item.ilvl]
	t += "\n".join(Hero.describe(item))
	if with_compare:
		var s = game.hero.slot_for(item)
		if game.hero.gear.has(s):
			var cur = game.hero.gear[s]
			t += "\n\n--- Equipped now: %s ---\n" % cur.name
			t += "\n".join(Hero.describe(cur))
	return t

func open_inventory():
	var v = _start("inventory", "Inventory")
	var h = game.hero
	var columns = _row(v)
	columns.add_theme_constant_override("separation", 22)
	var left = VBoxContainer.new()
	columns.add_child(left)
	_label(left, "Equipped (click to remove)", Color(0.95, 0.82, 0.5))
	for s in Hero.SLOTS:
		var label = s.trim_suffix("1").trim_suffix("2").trim_suffix("3").capitalize()
		if h.gear.has(s):
			var it = h.gear[s]
			_button(left, "%s: %s" % [label, it.name], func():
				h.unequip(s)
				game.gear_changed()
				open_inventory(), 300, Hero.RARITY_COLORS[it.rarity], _tip(it, false))
		else:
			_button(left, "%s: empty" % label, func(): pass, 300).disabled = true
	var mid = VBoxContainer.new()
	columns.add_child(mid)
	var selling = game.world.is_town
	_label(mid, "Bag %d/%d  -  click to equip, right-click to %s" % [h.bag.size(), Hero.BAG_SIZE, "sell" if selling else "discard"], Color(0.95, 0.82, 0.5))
	var grid = GridContainer.new()
	grid.columns = 2
	mid.add_child(grid)
	for i in Hero.BAG_SIZE / 2 * 2:
		if i >= h.bag.size(): break
		var it = h.bag[i]
		var b = _button(grid, it.name, func():
			h.equip(i)
			game.gear_changed()
			open_inventory(), 215, Hero.RARITY_COLORS[it.rarity], _tip(it, true))
		b.custom_minimum_size.y = 24
		b.add_theme_font_size_override("font_size", 12)
		for st in ["normal", "hover", "pressed"]:
			var box = _box(Color(0.16, 0.14, 0.13) if st == "normal" else Color(0.28, 0.23, 0.16), Color(0.4, 0.33, 0.22))
			box.set_content_margin_all(3)
			b.add_theme_stylebox_override(st, box)
		b.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
				if selling: h.gold += Hero.price(it) / 3
				h.bag.remove_at(i)
				game.gear_changed()
				open_inventory())
	if h.bag.is_empty():
		_label(mid, "Nothing yet. Press F next to an item to pick it up.", Color(0.6, 0.6, 0.6))
	elif selling:
		_button(mid, "Sell all Normal and Magic gear", func():
			for i in range(h.bag.size() - 1, -1, -1):
				var it = h.bag[i]
				if it.rarity < 2 and it.slot != "charm":
					h.gold += Hero.price(it) / 3
					h.bag.remove_at(i)
			open_inventory(), 440)
	var right = VBoxContainer.new()
	columns.add_child(right)
	_label(right, "Character", Color(0.95, 0.82, 0.5))
	var st = h.st
	_label(right, "Strength %d\nDexterity %d\nIntelligence %d\n\nLife %d\nMana %d\nDamage %d to %d\nAttacks per second %.2f\nCritical chance %d%%\nIncreased damage %d%%\nArmour %d\nBlock %d%%\nFire res %d%%\nCold res %d%%\nLightning res %d%%\nChaos res %d%%\nMovement %.1f\nLife per second %.1f" % [st.str, st.dex, st.int, st.life, st.mana, st.min, st.max, st.aps, st.crit, st.inc_dmg, st.armor, st.block, st.res_fire, st.res_cold, st.res_light, st.res_chaos, st.move, st.regen])
	_button(v, "Close  (I)", close, 300).size_flags_horizontal = Control.SIZE_SHRINK_CENTER

func open_vendor():
	var v = _start("vendor", "Vendor")
	var h = game.hero
	_label(v, "Your gold: %d" % h.gold, Color(1, 0.85, 0.4)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in game.stock.size():
		var it = game.stock[i]
		var cost = Hero.price(it)
		var b = _button(v, "%s   -  %d gold" % [it.name, cost], func():
			if h.gold >= cost and h.bag.size() < Hero.BAG_SIZE:
				h.gold -= cost
				h.bag.append(it)
				game.stock.remove_at(i)
				open_vendor(), 460, Hero.RARITY_COLORS[it.rarity], _tip(it, true))
		b.disabled = h.gold < cost
	_label(v, "To sell, open your inventory (I) here in the village and right-click items.", Color(0.65, 0.65, 0.65), 13)
	_button(v, "Close", close, 460)

# ---------- the smith ----------
var smith_tab = "relic"
var smith_slot = "weapon"

func open_smith(tab = ""):
	if tab != "": smith_tab = tab
	var v = _start("smith", "The Camp Smith")
	var h = game.hero
	var have = []
	for k in C.PARTS: have.append("%s %d" % [C.PARTS[k].name, h.parts.get(k, 0)])
	if h.hunt_open(): have.append("Moonsilver %d" % h.parts.get("moon", 0))
	_label(v, "Gold %d     %s" % [h.gold, "    ".join(have)], Color(1, 0.85, 0.4), 14).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tabs = _row(v)
	for t in [["relic", "Trophy relics"], ["temper", "Temper"], ["imbue", "Imbue"]]:
		_button(tabs, t[1], open_smith.bind(t[0]), 180, Color(1, 0.85, 0.4) if smith_tab == t[0] else null)
	if smith_tab == "relic":
		_label(v, "Each boss leaves a trophy. The smith turns it into something only that boss could give.", Color(0.8, 0.78, 0.74), 13)
		var list = _scroll(v, Vector2(980, 400))
		# relics you can work on come first
		var order = C.RELICS.keys()
		var mine = order.filter(func(b): return h.parts.get(b, 0) > 0)
		for boss in mine + order.filter(func(b): return not b in mine):
			var r = C.RELICS[boss]
			var row = _row(list)
			row.alignment = BoxContainer.ALIGNMENT_BEGIN
			var tip = []
			for k in r.stats: tip.append(Hero.stat_text(k, r.stats[k]))
			if r.slot == "weapon": tip.append("Made in your class's weapon type")
			var ok = h.has_parts(h.relic_cost(boss), r.gold) and h.bag.size() < Hero.BAG_SIZE
			var b = _button(row, r.name, func():
				if h.make_relic(boss): _crafted("relic"), 230, Hero.RARITY_COLORS[3], "\n".join(tip))
			b.disabled = not ok
			_label(row, C.cost_text(h.relic_cost(boss), r.gold, h.parts), Color(0.7, 0.9, 0.7) if ok else Color(0.65, 0.6, 0.58), 12).custom_minimum_size.x = 640
	else:
		var slots = GridContainer.new()
		slots.columns = 4
		v.add_child(slots)
		for s in Hero.SLOTS:
			if s.begins_with("charm") or not h.gear.has(s): continue
			var it = h.gear[s]
			var plus = " +%d" % it.temper if it.get("temper", 0) > 0 else ""
			_button(slots, s.capitalize() + plus, func():
				smith_slot = s
				open_smith(), 170, Color(1, 0.9, 0.5) if smith_slot == s else Hero.RARITY_COLORS[it.rarity], "\n".join(Hero.describe(it)))
		if not h.gear.has(smith_slot): smith_slot = "weapon"
		var item = h.gear[smith_slot]
		_label(v, "%s\n%s" % [item.name, "\n".join(Hero.describe(item))], Hero.RARITY_COLORS[item.rarity], 14)
		if smith_tab == "temper":
			if item.get("temper", 0) >= BAL.TEMPER_MOON_MAX:
				_label(v, "This item is tempered as far as it can go.", Color(0.8, 0.8, 0.8))
			else:
				var c = h.temper_cost(item)
				var b = _button(v, "Temper to +%d" % (item.get("temper", 0) + 1), func():
					if h.temper(smith_slot): _crafted("temper"), 300)
				b.disabled = not h.has_parts(c.parts, c.gold)
				_label(v, C.cost_text(c.parts, c.gold, h.parts), Color(0.75, 0.75, 0.7), 13)
		else:
			_label(v, "Choose one line to add. Imbuing again replaces it. Costs %d parts and %d gold." % [BAL.IMBUE_PARTS, BAL.IMBUE_GOLD], Color(0.8, 0.78, 0.74), 13)
			for part in C.IMBUE:
				var row = _row(v)
				_label(row, C.PARTS[part].name, C.PARTS[part].color, 14).custom_minimum_size.x = 110
				for key in C.IMBUE[part]:
					var what = D.AFFIXES[key][0].replace("%d%%", "%").replace("+%d", "+").replace("%d ", "").replace("Adds ", "added ")
					var b = _button(row, what, func():
						if h.imbue(smith_slot, part, key): _crafted("imbue"), 290)
					b.disabled = not h.has_parts({part: BAL.IMBUE_PARTS}, BAL.IMBUE_GOLD)
	_button(v, "Close  (Esc)", close, 260).size_flags_horizontal = Control.SIZE_SHRINK_CENTER

func _crafted(tab):
	game.sfx.play("level")
	game.gear_changed()
	game._save()
	open_smith(tab)
